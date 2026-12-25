"""Download official brand SVG logos, render crisp 256x256 PNGs, and upload to Odoo."""
from __future__ import annotations

import base64
from pathlib import Path
import subprocess
import time
import urllib.request

from _webp import to_webp

TOOLS_DIR = Path(__file__).resolve().parent
BRAND_LOGOS_DIR = TOOLS_DIR / "brand_logos"

CHROME_PATHS = [
    r"C:\Program Files\Google\Chrome\Application\chrome.exe",
    r"C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe",
    r"C:\Program Files\Microsoft\Edge\Application\msedge.exe",
]

# Brand -> (source_url, wait_after_fetch)
# cdn.simpleicons.org/<slug>/<hex> natively returns a valid colored SVG
BRAND_SOURCES: dict[str, tuple[str, float]] = {
    "Apple": ("https://cdn.simpleicons.org/apple/111111", 0.0),
    "Samsung": ("https://cdn.simpleicons.org/samsung/1428A0", 0.0),
    "OnePlus": ("https://cdn.simpleicons.org/oneplus/F5010C", 0.0),
    "Xiaomi": ("https://cdn.simpleicons.org/xiaomi/FF6900", 0.0),
    "Google": ("https://commons.wikimedia.org/wiki/Special:FilePath/Google_%22G%22_logo.svg", 0.5),
    "Vivo": ("https://cdn.simpleicons.org/vivo/415FFF", 0.0),
    "OPPO": ("https://cdn.simpleicons.org/oppo/046A38", 0.0),
    "Realme": ("https://commons.wikimedia.org/wiki/Special:FilePath/Realme_logo.svg", 0.5),
    "Motorola": ("https://cdn.simpleicons.org/motorola/001428", 0.0),
    "Nothing": ("https://commons.wikimedia.org/wiki/Special:FilePath/Nothing_logo.svg", 0.5),
    "iQOO": ("https://commons.wikimedia.org/wiki/Special:FilePath/IQOO_logo.svg", 0.5),
    "POCO": ("https://commons.wikimedia.org/wiki/Special:FilePath/POCO_logo.svg", 0.5),
    "Nokia": ("https://cdn.simpleicons.org/nokia/005AFF", 0.0),
    "Honor": ("https://cdn.simpleicons.org/honor/111111", 0.0),
    "ASUS": ("https://cdn.simpleicons.org/asus/00539B", 0.0),
    "Infinix": ("https://commons.wikimedia.org/wiki/Special:FilePath/Infinix_logo.svg", 0.5),
}


def _find_browser() -> str:
    for p in CHROME_PATHS:
        if Path(p).exists():
            return p
    raise RuntimeError("Neither Chrome nor Edge found for SVG rasterization")


def _slug(name: str) -> str:
    return name.strip().lower().replace(" ", "_")


def download_and_render_logos() -> dict[str, Path]:
    BRAND_LOGOS_DIR.mkdir(parents=True, exist_ok=True)
    browser = _find_browser()
    results: dict[str, Path] = {}

    for brand, (url, delay) in BRAND_SOURCES.items():
        slug = _slug(brand)
        png_path = BRAND_LOGOS_DIR / f"{slug}.png"
        svg_path = BRAND_LOGOS_DIR / f"{slug}.svg"

        req = urllib.request.Request(url, headers={"User-Agent": "iCONCatalogBot/1.0"})
        with urllib.request.urlopen(req, timeout=20) as r:
            svg_bytes = r.read()

        svg_path.write_bytes(svg_bytes)

        html_path = BRAND_LOGOS_DIR / f"{slug}.html"
        html_doc = f"""<!doctype html>
<html>
<head><meta charset="utf-8">
<style>
  html, body {{
    margin: 0; padding: 0; width: 256px; height: 256px;
    background: #ffffff;
    display: flex; align-items: center; justify-content: center;
    overflow: hidden;
  }}
  img {{
    width: 192px;
    height: 192px;
    object-fit: contain;
    display: block;
  }}
</style>
</head>
<body><img src="{svg_path.as_uri()}" alt="{brand}"></body>
</html>"""
        html_path.write_text(html_doc, encoding="utf-8")

        cmd = [
            browser,
            "--headless=new",
            "--disable-gpu",
            "--hide-scrollbars",
            "--window-size=256,256",
            "--force-device-scale-factor=1",
            f"--screenshot={png_path}",
            html_path.as_uri(),
        ]
        subprocess.run(cmd, check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        html_path.unlink(missing_ok=True)
        svg_path.unlink(missing_ok=True)
        results[brand] = png_path
        print(f"Rendered {brand:10s} -> {png_path.name} ({png_path.stat().st_size} bytes)")
        if delay:
            time.sleep(delay)

    return results


def load_brand_logos_into_odoo(env, webp: bool = False) -> int:
    Brand = env["icon.device.brand"].with_context(active_test=False)
    updated = 0
    for brand_rec in Brand.search([]):
        png_path = BRAND_LOGOS_DIR / f"{_slug(brand_rec.name)}.png"
        if not png_path.exists():
            print(f"MISSING logo file for brand: {brand_rec.name}")
            continue
        data = png_path.read_bytes()
        b64 = base64.b64encode(to_webp(data, lossless=True) if webp else data).decode("ascii")
        brand_rec.write({"logo": b64})
        updated += 1
        print(f"Updated Odoo brand logo: {brand_rec.name} (id={brand_rec.id})")
    env.cr.commit()
    return updated


if __name__ == "__main__":
    download_and_render_logos()
