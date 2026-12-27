"""Parse iCON Phone Model Catalogue HTML, download GSMArena images, and load into Odoo.

CLI usage (with Odoo Python):
  Parse + download images:
    python import_gsmarena_catalog.py --download

Odoo shell usage (upload brands, models, and images into Odoo DB):
  Get-Content run_upload.py | python odoo-bin shell -c odoo.conf -d icon_native_dev --no-http
  where run_upload.py calls:
    from addons.icon_mobile.tools.import_gsmarena_catalog import load_into_odoo
    load_into_odoo(env)
"""
from __future__ import annotations

import argparse
import base64
from concurrent.futures import ThreadPoolExecutor, as_completed
from html.parser import HTMLParser
import json
import os
from pathlib import Path
import re
import threading
import time
import urllib.error
import urllib.parse
import urllib.request

from _webp import to_webp

TOOLS_DIR = Path(__file__).resolve().parent
HTML_PATH = TOOLS_DIR / "icon_phone_catalogue.html"
JSON_PATH = TOOLS_DIR / "gsmarena_catalog.json"
IMAGES_DIR = TOOLS_DIR / "catalog_images"

# Canonical brand names matching existing Odoo icon.device.brand records
BRAND_NAME_MAP = {
    "oppo": "OPPO",
    "apple": "Apple",
    "xiaomi": "Xiaomi",
    "samsung": "Samsung",
    "vivo": "Vivo",
    "oneplus": "OnePlus",
    "realme": "Realme",
    "motorola": "Motorola",
    "nokia": "Nokia",
    "honor": "Honor",
    "asus": "ASUS",
    "google": "Google",
    "poco": "POCO",
    "infinix": "Infinix",
    "iqoo": "iQOO",
}

# Explicit alias mapping between (canonical_brand, html_model_name) and existing DB model names
# so curated records (specs, variants, repair pricing, refurbished listings) are preserved/enriched
# rather than duplicated.
EXISTING_MODEL_ALIASES = {
    ("Samsung", "Galaxy A55"): "Galaxy A55 5G",
    ("Samsung", "Galaxy A54"): "Galaxy A54 5G",
    ("OnePlus", "12"): "OnePlus 12",
    ("OnePlus", "12R"): "OnePlus 12R",
    ("OnePlus", "11"): "OnePlus 11",
    ("OnePlus", "Nord CE3"): "Nord CE 3 5G",
    ("Xiaomi", "14"): "Xiaomi 14",
    ("Xiaomi", "Redmi Note 13 Pro"): "Redmi Note 13 Pro 5G",
    ("Vivo", "V29"): "V29 5G",
}

HEADERS = {
    "User-Agent": (
        "Mozilla/5.0 (Windows NT 10.0; Win64; x64) "
        "AppleWebKit/537.36 (KHTML, like Gecko) "
        "Chrome/131.0.0.0 Safari/537.36"
    ),
    "Referer": "https://www.gsmarena.com/",
    "Accept": "image/avif,image/webp,image/apng,image/svg+xml,image/*,*/*;q=0.8",
}


class _CatalogueHTMLParser(HTMLParser):
    """Stream-parses <section>, .family <h3>, and <tbody><tr> rows from the catalogue HTML."""

    def __init__(self) -> None:
        super().__init__(convert_charrefs=True)
        self.brands: list[dict] = []
        self.rows: list[dict] = []

        self._cur_section_id: str | None = None
        self._cur_brand: str | None = None
        self._cur_series: str = ""

        self._in_h2 = False
        self._in_h3 = False
        self._in_small = False
        self._heading_buf: list[str] = []

        self._in_tbody = False
        self._in_tr = False
        self._cur_cell_tag: str | None = None
        self._cur_cell_class: str = ""
        self._cell_buf: list[str] = []
        self._cur_href: str | None = None
        self._in_a = False
        self._a_buf: list[str] = []

        self._row_model: str = ""
        self._row_release: str = ""
        self._row_image_url: str = ""
        self._row_source_url: str = ""

    def handle_starttag(self, tag: str, attrs: list[tuple[str, str | None]]) -> None:
        attr_map = dict(attrs)
        cls = attr_map.get("class") or ""

        if tag == "section" and "id" in attr_map:
            self._cur_section_id = attr_map["id"]
            self._cur_brand = None
            self._cur_series = ""
        elif tag == "h2" and self._cur_section_id is not None:
            self._in_h2 = True
            self._heading_buf = []
        elif tag == "h3" and self._cur_section_id is not None:
            self._in_h3 = True
            self._heading_buf = []
        elif tag == "small" and (self._in_h2 or self._in_h3):
            self._in_small = True
        elif tag == "tbody" and self._cur_section_id is not None:
            self._in_tbody = True
        elif tag == "tr" and self._in_tbody:
            self._in_tr = True
            self._row_model = ""
            self._row_release = ""
            self._row_image_url = ""
            self._row_source_url = ""
        elif tag in ("th", "td") and self._in_tr:
            self._cur_cell_tag = tag
            self._cur_cell_class = cls
            self._cell_buf = []
        elif tag == "a" and self._in_tr:
            self._in_a = True
            self._cur_href = attr_map.get("href") or ""
            self._a_buf = []

    def handle_endtag(self, tag: str) -> None:
        if tag == "small":
            self._in_small = False
        elif tag == "h2" and self._in_h2:
            self._in_h2 = False
            raw_brand = "".join(self._heading_buf).strip()
            canonical = BRAND_NAME_MAP.get(raw_brand.lower(), raw_brand)
            self._cur_brand = canonical
            self.brands.append({
                "id": self._cur_section_id,
                "name": canonical,
                "raw_name": raw_brand,
            })
        elif tag == "h3" and self._in_h3:
            self._in_h3 = False
            self._cur_series = "".join(self._heading_buf).strip()
        elif tag == "a" and self._in_a:
            self._in_a = False
            link_text = "".join(self._a_buf).strip().lower()
            href = (self._cur_href or "").strip()
            if "image" in link_text and href:
                self._row_image_url = href
            elif "detail" in link_text and href:
                self._row_source_url = href
            self._cur_href = None
        elif tag in ("th", "td") and self._cur_cell_tag == tag:
            text = " ".join("".join(self._cell_buf).split())
            if tag == "th":
                self._row_model = text
            elif "release-date" in self._cur_cell_class:
                self._row_release = text
            self._cur_cell_tag = None
            self._cur_cell_class = ""
        elif tag == "tr" and self._in_tr:
            self._in_tr = False
            if self._cur_brand and self._row_model:
                m_year = re.search(r"\b(20\d{2})\b", self._row_release)
                year = int(m_year.group(1)) if m_year else None
                self.rows.append({
                    "brand": self._cur_brand,
                    "series": self._cur_series,
                    "model": self._row_model,
                    "release_date": self._row_release,
                    "release_year": year,
                    "image_url": self._row_image_url,
                    "source_url": self._row_source_url,
                })
        elif tag == "tbody":
            self._in_tbody = False
        elif tag == "section":
            self._cur_section_id = None
            self._cur_brand = None
            self._cur_series = ""

    def handle_data(self, data: str) -> None:
        if (self._in_h2 or self._in_h3) and not self._in_small:
            self._heading_buf.append(data)
        if self._cur_cell_tag:
            self._cell_buf.append(data)
        if self._in_a:
            self._a_buf.append(data)


def image_filename_for_url(url: str) -> str:
    """Derive a stable safe local filename from a GSMArena image URL."""
    parsed = urllib.parse.urlparse(url)
    base = os.path.basename(parsed.path) or "device.jpg"
    safe = re.sub(r"[^A-Za-z0-9._-]", "_", base)
    return safe


def parse_html_catalogue(html_path: Path = HTML_PATH, json_path: Path = JSON_PATH) -> dict:
    """Parse HTML catalogue and write structured JSON."""
    text = html_path.read_text(encoding="utf-8")
    parser = _CatalogueHTMLParser()
    parser.feed(text)

    for row in parser.rows:
        url = row["image_url"]
        row["image_file"] = image_filename_for_url(url) if url else ""

    payload = {
        "brand_count": len(parser.brands),
        "model_count": len(parser.rows),
        "brands": parser.brands,
        "models": parser.rows,
    }
    json_path.write_text(json.dumps(payload, indent=2, ensure_ascii=False), encoding="utf-8")
    return payload


def _is_valid_image(data: bytes) -> bool:
    if len(data) < 400:
        return False
    return (
        data.startswith(b"\xff\xd8\xff")  # JPEG
        or data.startswith(b"\x89PNG\r\n\x1a\n")  # PNG
        or (data[:4] == b"RIFF" and data[8:12] == b"WEBP")  # WEBP
        or data.startswith(b"GIF8")
    )


def _download_one(url: str, dest: Path, retries: int = 3) -> tuple[str, str]:
    """Download one URL with retries and backoff. Returns (status, detail)."""
    if dest.exists() and dest.stat().st_size >= 400:
        return ("cached", str(dest.name))

    last_err = ""
    for attempt in range(retries):
        req = urllib.request.Request(url, headers=HEADERS)
        try:
            with urllib.request.urlopen(req, timeout=20) as resp:
                data = resp.read()
            if not _is_valid_image(data):
                last_err = f"invalid image bytes ({len(data)})"
            else:
                tmp = dest.with_suffix(dest.suffix + ".part")
                tmp.write_bytes(data)
                tmp.replace(dest)
                return ("downloaded", f"{dest.name} ({len(data)} B)")
        except urllib.error.HTTPError as exc:
            last_err = f"HTTP {exc.code}"
            if exc.code == 404:
                break
        except Exception as exc:
            last_err = str(exc)

        time.sleep(0.7 * (attempt + 1))

    return ("failed", f"{url} -> {last_err}")


def download_all_images(
    catalog: dict,
    images_dir: Path = IMAGES_DIR,
    workers: int = 10,
) -> dict:
    """Download all unique GSMArena device images into images_dir."""
    images_dir.mkdir(parents=True, exist_ok=True)
    unique_urls: dict[str, Path] = {}
    for item in catalog["models"]:
        url = item.get("image_url") or ""
        fname = item.get("image_file") or ""
        if url and fname and url not in unique_urls:
            unique_urls[url] = images_dir / fname

    print(f"Unique image URLs to sync: {len(unique_urls)} -> {images_dir}")
    stats = {"downloaded": 0, "cached": 0, "failed": 0}
    failures: list[str] = []
    lock = threading.Lock()
    done_count = 0
    total = len(unique_urls)

    with ThreadPoolExecutor(max_workers=workers) as pool:
        futs = {pool.submit(_download_one, url, dest): url for url, dest in unique_urls.items()}
        for fut in as_completed(futs):
            status, detail = fut.result()
            with lock:
                done_count += 1
                stats[status] += 1
                if status == "failed":
                    failures.append(detail)
                if done_count % 200 == 0 or done_count == total:
                    print(
                        f"Progress {done_count}/{total}: "
                        f"downloaded={stats['downloaded']} cached={stats['cached']} failed={stats['failed']}",
                        flush=True,
                    )

    if failures:
        fail_log = TOOLS_DIR / "download_failures.txt"
        fail_log.write_text("\n".join(failures), encoding="utf-8")
        print(f"Wrote {len(failures)} failures to {fail_log}")
    return {"total_unique": total, **stats, "failures": failures}


def _normalize_name(name: str) -> str:
    return re.sub(r"\s+", " ", (name or "").strip()).lower()


def load_into_odoo(
    env,
    json_path: Path = JSON_PATH,
    images_dir: Path = IMAGES_DIR,
    commit_every: int = 100,
    webp: bool = False,
) -> dict:
    """Upsert all brands, device models, and local images into Odoo via ORM.

    ``webp`` saves the pictures as WebP. The files in ``images_dir`` stay as they are.
    """
    if not json_path.exists():
        catalog = parse_html_catalogue(HTML_PATH, json_path)
    else:
        catalog = json.loads(json_path.read_text(encoding="utf-8"))

    Brand = env["icon.device.brand"].with_context(active_test=False)
    DeviceModel = env["icon.device.model"].with_context(active_test=False)

    # 1. Upsert all 15 brands
    existing_brands = Brand.search([])
    max_seq = max(existing_brands.mapped("sequence") or [12])
    brand_map: dict[str, object] = {}
    for b in existing_brands:
        brand_map[b.name.strip().lower()] = b

    brands_created = 0
    for binfo in catalog["brands"]:
        cname = binfo["name"]
        key = cname.strip().lower()
        if key not in brand_map:
            max_seq += 1
            rec = Brand.create({
                "name": cname,
                "sequence": max_seq,
                "active": True,
                "is_published": True,
                "is_popular": False,
            })
            brand_map[key] = rec
            brands_created += 1
            print(f"Created brand: {cname} (id={rec.id}, seq={max_seq})")

    env.cr.commit()

    # 2. Index existing device models per brand_id + normalized name
    existing_models_by_key: dict[tuple[int, str], object] = {}
    for dm in DeviceModel.search([]):
        existing_models_by_key[(dm.brand_id.id, _normalize_name(dm.name))] = dm

    # Pre-cache base64 image payloads per filename in memory? Read on demand (fast & low RAM)
    created = 0
    updated_images = 0
    updated_meta = 0
    skipped_dups = 0
    missing_image_files = 0
    seen_in_import: set[tuple[int, str]] = set()

    total_rows = len(catalog["models"])
    for idx, row in enumerate(catalog["models"], start=1):
        cname = row["brand"]
        brand_rec = brand_map[cname.strip().lower()]
        model_name = row["model"].strip()
        series = (row.get("series") or "").strip()
        release_year = row.get("release_year")
        img_file = row.get("image_file") or ""
        img_path = (images_dir / img_file) if img_file else None

        img_b64 = None
        if img_path and img_path.exists() and img_path.stat().st_size >= 400:
            data = img_path.read_bytes()
            img_b64 = base64.b64encode(to_webp(data) if webp else data).decode("ascii")
        else:
            missing_image_files += 1

        # Deduplicate exact repeats within the HTML itself
        import_key = (brand_rec.id, _normalize_name(model_name))
        if import_key in seen_in_import:
            skipped_dups += 1
            continue
        seen_in_import.add(import_key)

        # Match existing DB record directly or via known curated alias
        alias_target = EXISTING_MODEL_ALIASES.get((cname, model_name))
        dm = existing_models_by_key.get(import_key)
        if not dm and alias_target:
            dm = existing_models_by_key.get((brand_rec.id, _normalize_name(alias_target)))

        if dm:
            vals = {}
            if series and not dm.series:
                vals["series"] = series
            if release_year and not dm.release_year:
                vals["release_year"] = release_year
            if img_b64 and not dm.image_1920:
                vals["image_1920"] = img_b64
                updated_images += 1
            if not dm.active:
                vals["active"] = True
            if not dm.is_published:
                vals["is_published"] = True
            if vals:
                dm.write(vals)
                updated_meta += 1
        else:
            # Only what the name itself says. The catalogue has no network column,
            # and a guess would be shown to shoppers as a fact.
            lower_m = model_name.lower()
            network = "5G" if "5g" in lower_m else "4G" if "4g" in lower_m else False
            create_vals = {
                "name": model_name,
                "brand_id": brand_rec.id,
                "sequence": 100,
                "active": True,
                "is_published": True,
                "is_popular": False,
                "device_type": "phone",
                "series": series or False,
                "release_year": release_year or False,
                "network": network,
            }
            if img_b64:
                create_vals["image_1920"] = img_b64
            dm = DeviceModel.create(create_vals)
            existing_models_by_key[import_key] = dm
            created += 1

        if idx % commit_every == 0:
            env.cr.commit()
            print(
                f"Odoo import {idx}/{total_rows}: created={created} "
                f"updated_meta={updated_meta} filled_images={updated_images}",
                flush=True,
            )

    env.cr.commit()
    summary = {
        "brands_created": brands_created,
        "total_brands": Brand.search_count([]),
        "models_created": created,
        "existing_updated_meta": updated_meta,
        "existing_filled_images": updated_images,
        "skipped_html_duplicates": skipped_dups,
        "missing_image_files": missing_image_files,
        "total_models": DeviceModel.search_count([]),
    }
    print("DONE:", json.dumps(summary, indent=2))
    return summary


def verify_odoo_catalog() -> None:
    """Verify PostgreSQL record counts, image attachments, and live HTTP API/images."""
    import psycopg2

    pw_path = TOOLS_DIR.parents[2] / ".local-native" / "db-password"
    pw = pw_path.read_text(encoding="utf-8").strip()
    conn = psycopg2.connect(
        host="127.0.0.1", port=55440, user="icon_local", password=pw, dbname="icon_native_dev"
    )
    cur = conn.cursor()
    cur.execute("SELECT COUNT(*) FROM icon_device_brand")
    total_brands = cur.fetchone()[0]
    cur.execute("SELECT COUNT(*) FROM icon_device_model")
    total_models = cur.fetchone()[0]
    cur.execute(
        "SELECT COUNT(DISTINCT res_id) FROM ir_attachment "
        "WHERE res_model = %s AND res_field = %s",
        ("icon.device.model", "image_1920"),
    )
    with_img = cur.fetchone()[0]
    cur.execute(
        "SELECT b.name, COUNT(m.id) FROM icon_device_brand b "
        "LEFT JOIN icon_device_model m ON m.brand_id = b.id "
        "GROUP BY b.id, b.name ORDER BY b.sequence, b.name"
    )
    per_brand = cur.fetchall()
    cur.close()
    conn.close()

    print(f"DB total_brands={total_brands}, total_models={total_models}, models_with_image_1920={with_img}")
    for bname, cnt in per_brand:
        print(f"  {bname}: {cnt}")

    for path in [
        "/api/v1/brands?service=all",
        "/api/v1/models?service=all&q=Nokia",
        "/api/v1/models?service=all&q=Infinix",
    ]:
        with urllib.request.urlopen("http://localhost:8099" + path, timeout=15) as r:
            payload = json.loads(r.read().decode("utf-8"))
        d = payload.get("data", payload)
        items = d.get("items", d.get("brands", d)) if isinstance(d, dict) else d
        print(f"API {path} -> HTTP {r.status}, items={len(items) if isinstance(items, list) else d}")

    for img_url in [
        "http://localhost:8099/web/image/icon.device.model/1998/image_512",
        "http://localhost:8099/web/image/icon.device.model/24/image_512",
    ]:
        with urllib.request.urlopen(img_url, timeout=15) as r:
            body = r.read()
            print(f"IMG {img_url} -> HTTP {r.status}, {r.headers.get('Content-Type')}, {len(body)} bytes")


def main() -> None:
    parser = argparse.ArgumentParser(description="Parse catalogue HTML & download GSMArena images")
    parser.add_argument("--parse-only", action="store_true", help="Only parse HTML to JSON")
    parser.add_argument("--download", action="store_true", help="Parse HTML and download images")
    parser.add_argument("--verify", action="store_true", help="Verify DB counts and live API/images")
    parser.add_argument("--workers", type=int, default=10, help="Concurrent image download threads")
    args = parser.parse_args()

    if args.verify:
        verify_odoo_catalog()
        return

    catalog = parse_html_catalogue(HTML_PATH, JSON_PATH)
    print(
        f"Parsed {catalog['model_count']} models across {catalog['brand_count']} brands -> {JSON_PATH}"
    )
    if args.download and not args.parse_only:
        res = download_all_images(catalog, IMAGES_DIR, workers=args.workers)
        print("Download summary:", json.dumps({k: v for k, v in res.items() if k != "failures"}))


if __name__ == "__main__":
    main()
