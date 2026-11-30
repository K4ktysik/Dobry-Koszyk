"""Admin CLI.

python -m app.cli create-admin <email> <password>
python -m app.cli refresh-providers
"""

import sys

from sqlalchemy import select

from app.core.db import SessionLocal
from app.core.security import hash_password
from app.models import User
from app.services.accounts import create_user


def create_admin(email: str, password: str) -> None:
    if len(password) < 12:
        raise SystemExit("Admin password must have at least 12 characters.")
    with SessionLocal() as db:
        user = db.scalar(select(User).where(User.email == email.lower()))
        if user is None:
            user = create_user(db, email=email.lower(), password_hash=hash_password(password), is_guest=False)
        else:
            user.password_hash = hash_password(password)
        user.is_admin = True
        db.commit()
        print(f"Admin ready: {email} (id={user.id})")


def main(argv: list[str]) -> None:
    if len(argv) >= 3 and argv[0] == "create-admin":
        create_admin(argv[1], argv[2])
    elif argv[:1] == ["daily-sync"]:
        import json
        from pathlib import Path

        from app.services.snapshot import DEFAULT_OUT, daily_sync

        with SessionLocal() as db:
            print(json.dumps(daily_sync(db, Path(argv[1]) if len(argv) > 1 else DEFAULT_OUT), indent=1, default=str))
    elif argv[:1] == ["refresh-providers"]:
        from app.workers.scheduler import refresh_all

        print(refresh_all())
    else:
        print(__doc__)
        raise SystemExit(2)


if __name__ == "__main__":
    main(sys.argv[1:])
