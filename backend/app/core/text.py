"""Text normalisation for Polish/Russian/English product names and search."""

import re
import unicodedata

_EXTRA = str.maketrans({"ł": "l", "Ł": "l", "ё": "е", "Ё": "е", "ß": "ss"})
_SPACES = re.compile(r"\s+")
_NON_WORD = re.compile(r"[^\w\s%.,]")


def normalize(text: str) -> str:
    """casefold + strip diacritics (ą→a, ł→l, ż→z) + collapse whitespace. Cyrillic is kept."""
    t = text.translate(_EXTRA).casefold()
    t = "".join(c for c in unicodedata.normalize("NFKD", t) if not unicodedata.combining(c))
    # NFKD on Cyrillic й → и + breve; we removed the breve, which is acceptable for search keys.
    t = _NON_WORD.sub(" ", t)
    return _SPACES.sub(" ", t).strip()
