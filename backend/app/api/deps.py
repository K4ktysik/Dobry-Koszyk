from collections.abc import Callable

import jwt
from fastapi import Depends, Header, Request
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer
from sqlalchemy import select
from sqlalchemy.orm import Session

from app.core import clock
from app.core.db import get_db
from app.core.errors import Forbidden, Unauthorized
from app.core.security import decode_access_token
from app.models import IdempotencyKey, User

bearer = HTTPBearer(auto_error=False)


def current_user(creds: HTTPAuthorizationCredentials | None = Depends(bearer), db: Session = Depends(get_db)) -> User:
    if creds is None:
        raise Unauthorized("Missing bearer token")
    try:
        payload = decode_access_token(creds.credentials)
    except jwt.PyJWTError as e:
        raise Unauthorized("Invalid or expired token") from e
    user = db.get(User, int(payload["sub"]))
    if user is None or user.deleted_at is not None:
        raise Unauthorized("User not found")
    return user


def admin_user(user: User = Depends(current_user)) -> User:
    if not user.is_admin:
        raise Forbidden("Administrator role required")
    return user


def lang_of(request: Request, user: User | None = None) -> str:
    q = request.query_params.get("lang")
    if q in ("pl", "en", "ru"):
        return q
    if user and user.language in ("pl", "en", "ru"):
        return user.language
    al = (request.headers.get("accept-language") or "pl")[:2].lower()
    return al if al in ("pl", "en", "ru") else "pl"


class Idempotency:
    """Replay the stored response for a repeated Idempotency-Key from the same user."""

    def __init__(self, db: Session, user: User, key: str | None):
        self.db, self.user, self.key = db, user, key

    def cached(self) -> dict | None:
        if not self.key:
            return None
        row = self.db.scalar(
            select(IdempotencyKey).where(IdempotencyKey.user_id == self.user.id, IdempotencyKey.key == self.key)
        )
        return row.response if row else None

    def store(self, response: dict) -> dict:
        if self.key:
            self.db.add(IdempotencyKey(user_id=self.user.id, key=self.key, response=response, created_at=clock.now()))
        return response


def idempotency(
    idempotency_key: str | None = Header(default=None, max_length=80),
    db: Session = Depends(get_db),
    user: User = Depends(current_user),
) -> Idempotency:
    return Idempotency(db, user, idempotency_key)


Dep = Callable
