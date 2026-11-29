"""Users, households, permissions."""

import secrets
from datetime import datetime

from sqlalchemy import select
from sqlalchemy.orm import Session

from app.core import clock
from app.core.errors import Forbidden, NotFound
from app.models import AuditLog, Household, HouseholdMember, HouseholdPermission, User, UserPreferences

ROLE_RANK = {"viewer": 0, "editor": 1, "owner": 2}


def create_user(
    db: Session,
    *,
    email: str | None = None,
    password_hash: str | None = None,
    language: str = "pl",
    is_guest: bool = True,
) -> User:
    user = User(email=email, password_hash=password_hash, language=language, is_guest=is_guest)
    user.preferences = UserPreferences()
    db.add(user)
    db.flush()
    hh = Household(name="Dom", owner_user_id=user.id, invite_code=secrets.token_hex(4).upper())
    db.add(hh)
    db.flush()
    db.add(HouseholdPermission(household_id=hh.id, user_id=user.id, role="owner"))
    hh.members.append(HouseholdMember(name="Ja", user_id=user.id, age_group="adult", portion_pct=100))
    db.flush()
    return user


def household_for(db: Session, user: User, household_id: int | None = None, min_role: str = "viewer") -> Household:
    """Resolve the household a request acts on and check the user's role in it."""
    q = select(HouseholdPermission).where(HouseholdPermission.user_id == user.id)
    if household_id is not None:
        q = q.where(HouseholdPermission.household_id == household_id)
    perms = list(db.scalars(q.order_by(HouseholdPermission.id)))
    if not perms:
        raise NotFound("Household not found") if household_id else Forbidden("No household")
    # Prefer a household the user joined explicitly (family mode) over their own default one.
    perm = perms[-1] if household_id is None else perms[0]
    if ROLE_RANK[perm.role] < ROLE_RANK[min_role]:
        raise Forbidden("Insufficient household role")
    hh = db.get(Household, perm.household_id)
    assert hh is not None
    return hh


def role_in(db: Session, user: User, household_id: int) -> str | None:
    perm = db.scalar(
        select(HouseholdPermission).where(
            HouseholdPermission.user_id == user.id, HouseholdPermission.household_id == household_id
        )
    )
    return perm.role if perm else None


def audit(db: Session, user_id: int | None, action: str, entity: str, entity_id, before=None, after=None) -> None:
    db.add(
        AuditLog(
            user_id=user_id,
            action=action,
            entity=entity,
            entity_id=str(entity_id) if entity_id else None,
            before=before,
            after=after,
            created_at=clock.now(),
        )
    )


def now() -> datetime:
    return clock.now()
