"""Fixed-window rate limiter middleware. In-memory by default; uses Redis when DK_REDIS_URL is set so
limits are shared between workers."""

import time
from collections import defaultdict

from starlette.middleware.base import BaseHTTPMiddleware
from starlette.requests import Request
from starlette.responses import JSONResponse


def client_ip(request: Request) -> str:
    return request.client.host if request.client else "anon"


class WindowCounter:
    """Counts events per key in fixed windows (memory, or Redis when configured). Used for endpoint-specific
    limits that are stricter than the global per-minute limit."""

    def __init__(self, redis_url: str | None = None):
        self.counts: dict[tuple[str, int], int] = defaultdict(int)
        self.redis = None
        if redis_url:
            try:
                import redis  # optional dependency

                self.redis = redis.Redis.from_url(redis_url)
            except Exception:  # noqa: BLE001
                self.redis = None

    def add(self, key: str, window_s: int, amount: int = 1) -> int:
        """Adds `amount` to the current window of `key` and returns the new total."""
        window = int(time.time() // window_s)
        if self.redis is not None:
            try:
                rk = f"wc:{key}:{window_s}:{window}"
                n = int(self.redis.incrby(rk, amount))
                if n == amount:
                    self.redis.expire(rk, window_s + 5)
                return n
            except Exception:  # noqa: BLE001 - Redis down: fall back to memory
                pass
        self.counts[(key, window)] += amount
        if len(self.counts) > 100_000:
            for k in [k for k in self.counts if k[1] < window]:
                del self.counts[k]
        return self.counts[(key, window)]

    def reset(self) -> None:
        self.counts.clear()


class RateLimitMiddleware(BaseHTTPMiddleware):
    def __init__(self, app, per_minute: int, redis_url: str | None = None):
        super().__init__(app)
        self.per_minute = per_minute
        self.counts: dict[tuple[str, int], int] = defaultdict(int)
        self.redis = None
        if redis_url:
            try:
                import redis  # optional dependency

                self.redis = redis.Redis.from_url(redis_url)
            except Exception:  # noqa: BLE001 - fall back to memory if redis is unavailable
                self.redis = None

    def _key(self, request: Request) -> str:
        # Always the client IP: a client-chosen value (e.g. any Authorization header) would let an attacker
        # rotate keys and bypass the limit. Behind a tunnel/proxy, uvicorn --proxy-headers sets the real IP.
        return client_ip(request)

    async def dispatch(self, request: Request, call_next):
        if self.per_minute <= 0 or not request.url.path.startswith("/api/"):
            return await call_next(request)
        window = int(time.time() // 60)
        key = self._key(request)
        if self.redis is not None:
            rk = f"rl:{key}:{window}"
            n = self.redis.incr(rk)
            if n == 1:
                self.redis.expire(rk, 65)
        else:
            self.counts[(key, window)] += 1
            n = self.counts[(key, window)]
            if len(self.counts) > 50_000:
                for k in [k for k in self.counts if k[1] < window]:
                    del self.counts[k]
        if n > self.per_minute:
            return JSONResponse(
                status_code=429,
                content={"error": {"code": "rate_limited", "message": "Too many requests", "details": None}},
                headers={"Retry-After": "60"},
            )
        return await call_next(request)
