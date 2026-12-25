"""Turn a catalogue picture into WebP before it is saved in Odoo."""
from io import BytesIO

from PIL import Image
# Odoo limits Pillow to a few formats when it starts, and WebP is not one of
# them. Without this line saving as WebP fails inside an Odoo shell.
from PIL import WebPImagePlugin  # noqa: F401


def to_webp(data: bytes, quality: int = 90, lossless: bool = False) -> bytes:
    """The same picture at the same size, as WebP.

    Photos use ``quality``. Logos are flat colour with hard edges, where a lossy
    picture shows smudges and a lossless one is smaller anyway.
    """
    image = Image.open(BytesIO(data))
    if image.format == 'WEBP':
        return data
    if image.mode not in ('RGB', 'RGBA'):
        has_alpha = 'A' in image.getbands() or 'transparency' in image.info
        image = image.convert('RGBA' if has_alpha else 'RGB')
    out = BytesIO()
    image.save(out, 'WEBP', quality=quality, lossless=lossless, method=6)
    return out.getvalue()
