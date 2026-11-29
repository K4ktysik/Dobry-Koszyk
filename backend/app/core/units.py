"""Units of measure. Quantities are stored in the ingredient's base unit:
g (grams), ml (millilitres) or pcs (pieces). kg/l are display/input units only."""

from decimal import Decimal
from enum import StrEnum


class BaseUnit(StrEnum):
    G = "g"
    ML = "ml"
    PCS = "pcs"


INPUT_UNITS: dict[str, tuple[BaseUnit, Decimal]] = {
    "g": (BaseUnit.G, Decimal(1)),
    "kg": (BaseUnit.G, Decimal(1000)),
    "ml": (BaseUnit.ML, Decimal(1)),
    "l": (BaseUnit.ML, Decimal(1000)),
    "pcs": (BaseUnit.PCS, Decimal(1)),
    "szt": (BaseUnit.PCS, Decimal(1)),
}


def to_base(quantity: Decimal, unit: str) -> tuple[BaseUnit, Decimal]:
    try:
        base, factor = INPUT_UNITS[unit.lower()]
    except KeyError as e:
        raise ValueError(f"Unsupported unit: {unit}") from e
    return base, Decimal(quantity) * factor
