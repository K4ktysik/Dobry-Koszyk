"""Import all models so Alembic autogenerate and metadata.create_all see them."""

from app.models.catalog import *  # noqa: F401,F403
from app.models.planning import *  # noqa: F401,F403
from app.models.recipe import *  # noqa: F401,F403
from app.models.telegram import *  # noqa: F401,F403
from app.models.user import *  # noqa: F401,F403
