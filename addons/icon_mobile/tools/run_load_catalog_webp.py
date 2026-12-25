"""Load the brands, their logos and the phone models, with every picture as WebP.

Pipe it into an Odoo shell. It adds what is missing and never removes anything:

    odoo-bin shell -c odoo.conf -d <database> --no-http < addons/icon_mobile/tools/run_load_catalog_webp.py

The pictures go to whichever storage the database uses. On an empty database it is
much faster to load them into the local filestore first and then copy them to
Cloudflare with ``run_storage_migrate.py``.
"""
import os
import sys

sys.path.insert(0, os.environ.get(
    "ICON_TOOLS_DIR", r"d:\development\oodo\icon_mobile_phone_marketplace\addons\icon_mobile\tools"))
import fetch_brand_logos
import import_gsmarena_catalog

import_gsmarena_catalog.load_into_odoo(env, webp=True)  # noqa: F821 - provided by odoo shell
fetch_brand_logos.load_brand_logos_into_odoo(env, webp=True)  # noqa: F821
