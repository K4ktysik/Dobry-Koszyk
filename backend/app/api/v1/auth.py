from fastapi import APIRouter, Depends
from pydantic import BaseModel, EmailStr, Field
from sqlalchemy import select
from sqlalchemy.orm import Session

from app.api.deps import current_user
from app.core.db import get_db
from app.core.errors import Conflict, Unauthorized
from app.core.security import create_access_token, hash_password, verify_password
from app.models import User
from app.services.accounts import create_user

router = APIRouter(prefix="/auth", tags=["auth"])


class GuestIn(BaseModel):
    language: str = Field(default="pl", pattern="^(pl|en|ru)$")


class Credentials(BaseModel):
    email: EmailStr
    password: str = Field(min_length=8, max_length=128)


class TokenOut(BaseModel):
    access_token: str
    token_type: str = "bearer"
    user_id: int
    is_guest: bool


def _token(user: User) -> TokenOut:
    return TokenOut(
        access_token=create_access_token(user.id, is_admin=user.is_admin), user_id=user.id, is_guest=user.is_guest
    )


@router.post("/guest", response_model=TokenOut, status_code=201)
def guest(body: GuestIn, db: Session = Depends(get_db)):
    """Guest mode: no e-mail needed. The account can be upgraded later with /auth/upgrade."""
    user = create_user(db, language=body.language, is_guest=True)
    db.commit()
    return _token(user)


@router.post("/register", response_model=TokenOut, status_code=201)
def register(body: Credentials, db: Session = Depends(get_db)):
    if db.scalar(select(User).where(User.email == body.email.lower())):
        raise Conflict("E-mail already registered", code="email_taken")
    user = create_user(db, email=body.email.lower(), password_hash=hash_password(body.password), is_guest=False)
    db.commit()
    return _token(user)


@router.post("/upgrade", response_model=TokenOut)
def upgrade(body: Credentials, db: Session = Depends(get_db), user: User = Depends(current_user)):
    """Attach e-mail + password to a guest account, keeping all its data."""
    if not user.is_guest:
        raise Conflict("Account already registered", code="not_guest")
    if db.scalar(select(User).where(User.email == body.email.lower())):
        raise Conflict("E-mail already registered", code="email_taken")
    user.email, user.password_hash, user.is_guest = body.email.lower(), hash_password(body.password), False
    db.commit()
    return _token(user)


@router.post("/login", response_model=TokenOut)
def login(body: Credentials, db: Session = Depends(get_db)):
    user = db.scalar(select(User).where(User.email == body.email.lower(), User.deleted_at.is_(None)))
    if user is None or not user.password_hash or not verify_password(body.password, user.password_hash):
        raise Unauthorized("Invalid e-mail or password", code="invalid_credentials")
    return _token(user)
