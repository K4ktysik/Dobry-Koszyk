"""Money helpers. All amounts are integer grosze (1 PLN = 100 gr). Never use floats for money."""

from decimal import ROUND_HALF_UP, Decimal


def pln_to_grosze(value: str | int | Decimal) -> int:
    d = Decimal(str(value)).quantize(Decimal("0.01"), rounding=ROUND_HALF_UP)
    return int(d * 100)


def grosze_to_pln_str(grosze: int) -> str:
    sign = "-" if grosze < 0 else ""
    g = abs(grosze)
    return f"{sign}{g // 100},{g % 100:02d} zł"


def mul_ratio(grosze: int, numerator: int, denominator: int) -> int:
    """grosze * numerator / denominator, rounded half-up, integer-only."""
    if denominator <= 0:
        raise ValueError("denominator must be positive")
    q, r = divmod(grosze * numerator, denominator)
    return q + (1 if 2 * r >= denominator else 0)


def percent_off(grosze: int, percent_bp: int) -> int:
    """Apply a discount expressed in basis points (2500 = 25%). Returns discounted price."""
    return grosze - mul_ratio(grosze, percent_bp, 10_000)
