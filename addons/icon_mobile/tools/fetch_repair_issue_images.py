"""Render crisp 256x256 PNG repair issue illustrations and upload into Odoo icon.repair.issue."""
from __future__ import annotations

import base64
from pathlib import Path
import subprocess

TOOLS_DIR = Path(__file__).resolve().parent
REPAIR_IMAGES_DIR = TOOLS_DIR / "repair_issue_images"

CHROME_PATHS = [
    r"C:\Program Files\Google\Chrome\Application\chrome.exe",
    r"C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe",
    r"C:\Program Files\Microsoft\Edge\Application\msedge.exe",
]

# Each entry maps canonical lower-cased issue name -> (slug, accent_bg, inner_svg_elements)
# ViewBox for inner_svg_elements is 0 0 120 120 on top of a clean soft badge.
ISSUE_SVGS: dict[str, tuple[str, str, str]] = {
    "screen replacement": (
        "screen_replacement",
        "#ECFDF5",
        """
        <rect x="33" y="16" width="54" height="88" rx="10" fill="#063B28"/>
        <rect x="38" y="24" width="44" height="72" rx="5" fill="#D1FAE5"/>
        <rect x="52" y="19" width="16" height="3" rx="1.5" fill="#34D399"/>
        <path d="M40 38 L58 54 L46 66 L72 86" stroke="#EF4444" stroke-width="3.2" fill="none" stroke-linecap="round" stroke-linejoin="round"/>
        <path d="M58 54 L76 42 M46 66 L39 74" stroke="#EF4444" stroke-width="2.4" fill="none" stroke-linecap="round"/>
        <circle cx="80" cy="84" r="16" fill="#A3E635" stroke="#063B28" stroke-width="3"/>
        <path d="M74 84 L78 88 L87 79" stroke="#063B28" stroke-width="3.5" fill="none" stroke-linecap="round" stroke-linejoin="round"/>
        """,
    ),
    "battery replacement": (
        "battery_replacement",
        "#F0FDF4",
        """
        <rect x="50" y="16" width="20" height="8" rx="3" fill="#063B28"/>
        <rect x="34" y="23" width="52" height="80" rx="9" fill="#063B28"/>
        <rect x="40" y="29" width="40" height="68" rx="5" fill="#ECFDF5"/>
        <rect x="44" y="54" width="32" height="39" rx="3" fill="#A3E635"/>
        <polygon points="63,36 49,62 59,62 56,84 72,56 62,56" fill="#063B28"/>
        """,
    ),
    "back panel replacement": (
        "back_panel_replacement",
        "#EEF2FF",
        """
        <rect x="33" y="16" width="54" height="88" rx="10" fill="#1E293B"/>
        <rect x="37" y="20" width="46" height="80" rx="7" fill="#E2E8F0"/>
        <rect x="41" y="24" width="22" height="24" rx="5" fill="#063B28"/>
        <circle cx="48" cy="31" r="4" fill="#94A3B8" stroke="#FFFFFF" stroke-width="1.5"/>
        <circle cx="48" cy="41" r="4" fill="#94A3B8" stroke="#FFFFFF" stroke-width="1.5"/>
        <circle cx="57" cy="36" r="3.5" fill="#A3E635"/>
        <path d="M56 58 L74 74 L62 84" stroke="#F59E0B" stroke-width="3.2" fill="none" stroke-linecap="round" stroke-linejoin="round"/>
        <circle cx="60" cy="68" r="3" fill="none"/>
        """,
    ),
    "charging port repair": (
        "charging_port_repair",
        "#FEF3C7",
        """
        <rect x="30" y="16" width="60" height="36" rx="8" fill="#063B28"/>
        <rect x="44" y="40" width="32" height="8" rx="4" fill="#A3E635"/>
        <rect x="48" y="48" width="24" height="10" rx="2" fill="#94A3B8"/>
        <rect x="43" y="58" width="34" height="24" rx="5" fill="#0F172A"/>
        <rect x="55" y="82" width="10" height="22" rx="4" fill="#334155"/>
        <polygon points="62,62 54,71 59,71 57,79 66,69 61,69" fill="#A3E635"/>
        """,
    ),
    "back camera repair": (
        "back_camera_repair",
        "#ECFDF5",
        """
        <rect x="26" y="24" width="68" height="72" rx="16" fill="#063B28"/>
        <circle cx="46" cy="46" r="14" fill="#1E293B" stroke="#A3E635" stroke-width="3"/>
        <circle cx="46" cy="46" r="6" fill="#38BDF8"/>
        <circle cx="44" cy="44" r="2" fill="#FFFFFF"/>
        <circle cx="46" cy="76" r="14" fill="#1E293B" stroke="#94A3B8" stroke-width="2.5"/>
        <circle cx="46" cy="76" r="6" fill="#38BDF8"/>
        <circle cx="76" cy="60" r="12" fill="#1E293B" stroke="#A3E635" stroke-width="2.5"/>
        <circle cx="76" cy="60" r="5" fill="#38BDF8"/>
        <circle cx="76" cy="36" r="4.5" fill="#FDE047"/>
        """,
    ),
    "front camera repair": (
        "front_camera_repair",
        "#E0F2FE",
        """
        <rect x="31" y="16" width="58" height="88" rx="10" fill="#063B28"/>
        <rect x="36" y="23" width="48" height="74" rx="6" fill="#F8FAFC"/>
        <circle cx="60" cy="33" r="6.5" fill="#0F172A"/>
        <circle cx="60" cy="33" r="3" fill="#38BDF8"/>
        <circle cx="60" cy="62" r="13" fill="#CBD5E1"/>
        <path d="M41 89 C45 77, 75 77, 79 89" fill="#94A3B8"/>
        <circle cx="60" cy="33" r="12" fill="none" stroke="#A3E635" stroke-width="3" stroke-dasharray="4 3"/>
        """,
    ),
    "speaker / earpiece repair": (
        "speaker_earpiece_repair",
        "#ECFDF5",
        """
        <polygon points="22,48 40,48 62,28 62,92 40,72 22,72" fill="#063B28" stroke="#063B28" stroke-width="4" stroke-linejoin="round"/>
        <path d="M73 44 C82 52, 82 68, 73 76" stroke="#10B981" stroke-width="5.5" fill="none" stroke-linecap="round"/>
        <path d="M84 34 C98 48, 98 72, 84 86" stroke="#063B28" stroke-width="5.5" fill="none" stroke-linecap="round"/>
        <circle cx="33" cy="60" r="4" fill="#A3E635"/>
        """,
    ),
    "microphone repair": (
        "microphone_repair",
        "#F0FDF4",
        """
        <rect x="46" y="20" width="28" height="46" rx="14" fill="#063B28"/>
        <line x1="52" y1="33" x2="68" y2="33" stroke="#A3E635" stroke-width="3" stroke-linecap="round"/>
        <line x1="52" y1="42" x2="68" y2="42" stroke="#A3E635" stroke-width="3" stroke-linecap="round"/>
        <line x1="52" y1="51" x2="68" y2="51" stroke="#A3E635" stroke-width="3" stroke-linecap="round"/>
        <path d="M35 54 C35 72, 46 80, 60 80 C74 80, 85 72, 85 54" stroke="#063B28" stroke-width="5.5" fill="none" stroke-linecap="round"/>
        <line x1="60" y1="80" x2="60" y2="96" stroke="#063B28" stroke-width="5.5" stroke-linecap="round"/>
        <line x1="45" y1="96" x2="75" y2="96" stroke="#063B28" stroke-width="5.5" stroke-linecap="round"/>
        """,
    ),
    "water damage treatment": (
        "water_damage_treatment",
        "#E0F2FE",
        """
        <rect x="34" y="20" width="52" height="82" rx="9" fill="#063B28"/>
        <rect x="39" y="27" width="42" height="68" rx="5" fill="#F0F9FF"/>
        <path d="M60 36 C60 36, 44 55, 44 66 C44 75, 51 82, 60 82 C69 82, 76 75, 76 66 C76 55, 60 36, 60 36 Z" fill="#0284C7"/>
        <path d="M53 67 C53 72, 56 75, 60 76" stroke="#BAE6FD" stroke-width="3" fill="none" stroke-linecap="round"/>
        """,
    ),
    "software / data recovery": (
        "software_data_recovery",
        "#F5F3FF",
        """
        <rect x="33" y="16" width="54" height="88" rx="10" fill="#063B28"/>
        <rect x="38" y="23" width="44" height="74" rx="6" fill="#F8FAFC"/>
        <circle cx="60" cy="60" r="14" fill="none" stroke="#063B28" stroke-width="6" stroke-dasharray="7 4"/>
        <circle cx="60" cy="60" r="7" fill="#A3E635"/>
        <path d="M47 41 A19 19 0 0 1 76 46" stroke="#10B981" stroke-width="3.5" fill="none" stroke-linecap="round"/>
        <polygon points="78,40 78,49 69,48" fill="#10B981"/>
        """,
    ),
    "power / volume button repair": (
        "power_volume_button_repair",
        "#ECFDF5",
        """
        <rect x="44" y="16" width="42" height="88" rx="10" fill="#063B28"/>
        <rect x="49" y="23" width="32" height="74" rx="6" fill="#E2E8F0"/>
        <rect x="37" y="34" width="7" height="16" rx="2.5" fill="#A3E635" stroke="#063B28" stroke-width="2"/>
        <rect x="37" y="54" width="7" height="16" rx="2.5" fill="#A3E635" stroke="#063B28" stroke-width="2"/>
        <rect x="86" y="42" width="7" height="20" rx="2.5" fill="#EF4444" stroke="#063B28" stroke-width="2"/>
        <path d="M24 42 L33 42 M24 62 L33 62 M105 52 L96 52" stroke="#063B28" stroke-width="3" stroke-linecap="round"/>
        """,
    ),
}


def _find_browser() -> str:
    for p in CHROME_PATHS:
        if Path(p).exists():
            return p
    raise RuntimeError("Neither Chrome nor Edge found for rendering")


def generate_issue_images() -> dict[str, Path]:
    REPAIR_IMAGES_DIR.mkdir(parents=True, exist_ok=True)
    browser = _find_browser()
    results: dict[str, Path] = {}

    for key, (slug, bg, inner_svg) in ISSUE_SVGS.items():
        png_path = REPAIR_IMAGES_DIR / f"{slug}.png"
        html_path = REPAIR_IMAGES_DIR / f"{slug}.html"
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
</style>
</head>
<body>
<svg width="240" height="240" viewBox="0 0 120 120" xmlns="http://www.w3.org/2000/svg">
  <rect x="4" y="4" width="112" height="112" rx="26" fill="{bg}"/>
  {inner_svg}
</svg>
</body>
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
        results[key] = png_path
        print(f"Rendered {slug:28s} -> {png_path.stat().st_size} bytes")

    return results


def load_repair_issue_images_into_odoo(env) -> int:
    Issue = env["icon.repair.issue"].with_context(active_test=False)
    updated = 0
    for issue in Issue.search([]):
        entry = ISSUE_SVGS.get((issue.name or "").strip().lower())
        if not entry:
            print(f"No matching illustration key for issue: {issue.name}")
            continue
        png_path = REPAIR_IMAGES_DIR / f"{entry[0]}.png"
        if not png_path.exists():
            print(f"Missing PNG: {png_path}")
            continue
        b64 = base64.b64encode(png_path.read_bytes()).decode("ascii")
        issue.write({"image_1920": b64})
        updated += 1
        print(f"Updated repair issue image: {issue.name} (id={issue.id})")
    env.cr.commit()
    return updated


if __name__ == "__main__":
    generate_issue_images()
