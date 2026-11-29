"""Family mode: share a household (menu, shopping list, pantry) between accounts with roles."""

from typing import Literal

from fastapi import APIRouter, Depends
from pydantic import BaseModel, Field
from sqlalchemy import select
from sqlalchemy.orm import Session

from app.api.deps import current_user
from app.core.db import get_db
from app.core.errors import AppError, Forbidden, NotFound
from app.models import Household, HouseholdPermission, User
from app.services.accounts import audit, household_for

router = APIRouter(prefix="/households", tags=["households"])


class JoinIn(BaseModel):
    invite_code: str = Field(min_length=4, max_length=16)


class RoleIn(BaseModel):
    role: Literal["editor", "viewer"]


@router.get("/current")
def current(db: Session = Depends(get_db), user: User = Depends(current_user)):
    hh = household_for(db, user)
    perms = db.scalars(select(HouseholdPermission).where(HouseholdPermission.household_id == hh.id))
    my = next(
        p.role
        for p in db.scalars(
            select(HouseholdPermission).where(
                HouseholdPermission.household_id == hh.id, HouseholdPermission.user_id == user.id
            )
        )
    )
    return {
        "id": hh.id,
        "name": hh.name,
        "my_role": my,
        "invite_code": hh.invite_code if my == "owner" else None,
        "accounts": [
            {
                "user_id": p.user_id,
                "role": p.role,
                "display_name": (db.get(User, p.user_id).display_name or f"#{p.user_id}"),
            }
            for p in perms
        ],
        "eating_profiles": len(hh.members),
    }


@router.post("/join")
def join(body: JoinIn, db: Session = Depends(get_db), user: User = Depends(current_user)):
    hh = db.scalar(select(Household).where(Household.invite_code == body.invite_code.upper()))
    if hh is None:
        raise NotFound("Invalid invite code", code="invalid_invite")
    if db.scalar(
        select(HouseholdPermission).where(
            HouseholdPermission.household_id == hh.id, HouseholdPermission.user_id == user.id
        )
    ):
        raise AppError("Already a member", code="already_member", status_code=409)
    db.add(HouseholdPermission(household_id=hh.id, user_id=user.id, role="editor"))
    audit(db, user.id, "join", "households", hh.id)
    db.commit()
    return {"household_id": hh.id, "role": "editor"}


@router.patch("/{household_id}/permissions/{user_id}")
def set_role(
    household_id: int, user_id: int, body: RoleIn, db: Session = Depends(get_db), user: User = Depends(current_user)
):
    household_for(db, user, household_id, min_role="owner")
    perm = db.scalar(
        select(HouseholdPermission).where(
            HouseholdPermission.household_id == household_id, HouseholdPermission.user_id == user_id
        )
    )
    if perm is None:
        raise NotFound("Member not found")
    if perm.role == "owner":
        raise Forbidden("Owner role cannot be changed")
    before = perm.role
    perm.role = body.role
    audit(db, user.id, "set_role", "household_permissions", perm.id, {"role": before}, {"role": body.role})
    db.commit()
    return {"user_id": user_id, "role": perm.role}


@router.post("/{household_id}/leave", status_code=204)
def leave(household_id: int, db: Session = Depends(get_db), user: User = Depends(current_user)):
    perm = db.scalar(
        select(HouseholdPermission).where(
            HouseholdPermission.household_id == household_id, HouseholdPermission.user_id == user.id
        )
    )
    if perm is None:
        raise NotFound("Not a member")
    if perm.role == "owner":
        raise Forbidden("The owner cannot leave their own household")
    db.delete(perm)
    db.commit()
