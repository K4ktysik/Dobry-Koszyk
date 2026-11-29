"""Fixed-window rate limiter middleware. In-memory by default; uses Redis when DK_REDIS_URL is set so
limits are shared between workers."""

import time
from collections import defaultdict

from starlette.middleware.base import BaseHTTPMiddleware
from starlette.requests import Request
from starlette.responses import JSONResponse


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
        auth = request.headers.get("authorization", "")
        return auth[-24:] if auth else (request.client.host if request.client else "anon")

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
