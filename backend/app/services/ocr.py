"""Receipt photo -> text on the server (Tesseract, Polish model). Used by the Telegram bot and the Mini App, where
the phone's own OCR (ML Kit) is not available. The image is processed in memory and not stored."""

import io
import shutil
import subprocess

from PIL import Image, ImageFilter, ImageOps


class OcrUnavailable(RuntimeError):
    pass


def available() -> bool:
    return shutil.which("tesseract") is not None


def prepare(data: bytes) -> bytes:
    """Grayscale, upright, ~2400 px on the long side, stretched contrast, light denoise: much better results on
    phone photos of thermal paper than the raw image."""
    im = Image.open(io.BytesIO(data))
    im = ImageOps.exif_transpose(im).convert("L")
    w, h = im.size
    scale = 2400 / max(w, h)
    if scale > 1.05 or scale < 0.7:
        im = im.resize((max(1, int(w * scale)), max(1, int(h * scale))), Image.LANCZOS)
    im = ImageOps.autocontrast(im, cutoff=2).filter(ImageFilter.MedianFilter(3))
    out = io.BytesIO()
    im.save(out, format="PNG")
    return out.getvalue()


def recognize(data: bytes, timeout: int = 90) -> str:
    if not available():
        raise OcrUnavailable("tesseract is not installed")
    try:
        png = prepare(data)
    except Exception as e:  # noqa: BLE001 - not an image
        raise ValueError("not an image") from e
    r = subprocess.run(
        ["tesseract", "stdin", "stdout", "-l", "pol", "--psm", "6"],
        input=png,
        capture_output=True,
        timeout=timeout,
        check=False,
    )
    if r.returncode != 0:
        raise OcrUnavailable(r.stderr.decode(errors="replace")[:200])
    lines = [ln.rstrip() for ln in r.stdout.decode("utf-8", errors="replace").splitlines()]
    return "\n".join(ln for ln in lines if ln.strip())
