r"""Add the first four app headers: Plain light, New Year, Winter and Day sky.

All four are saved switched off. Look at one under App Header, set its dates if
it needs them, and press "Use in the app" yourself.

Print what would change (nothing is saved):

    & "C:\Program Files\Odoo 19.0.20261203\python\python.exe" `
        addons\icon_mobile\tools\build_app_headers.py `
        -c .local-native\odoo.conf -d icon_admin_test

Add ``--apply`` to save. A header whose name is already there is never changed,
switched on or not.

The files come from ``docs/new_ui/assets-odoo/header``. Set ICON_NEW_UI_ASSETS if
the ``assets-odoo`` folder is somewhere else.
"""
import base64
import os
import sys
from pathlib import Path

TOOLS_DIR = Path(__file__).resolve().parent
if str(TOOLS_DIR) not in sys.path:
    sys.path.insert(0, str(TOOLS_DIR))

ASSETS = Path(os.environ.get('ICON_NEW_UI_ASSETS') or TOOLS_DIR.parents[2] / 'docs' / 'new_ui' / 'assets-odoo')

HEADERS = [
    {'name': 'Plain light', 'top_color': '#D3DFF4', 'bottom_color': '#F6F9FE'},
    {'name': 'New Year', 'top_color': '#86ACF0', 'bottom_color': '#F0F5FD',
     'image': 'header_blue_sky.webp', 'animation': 'header_fireworks.json'},
    {'name': 'Winter', 'top_color': '#3D8FEA', 'bottom_color': '#EDF5FE', 'image': 'header_winter.webp'},
    {'name': 'Day sky', 'top_color': '#86ACF0', 'bottom_color': '#F0F5FD', 'image': 'header_day_sky.webp'},
]


def _values(header):
    """The header as Odoo stores it, with its files read in."""
    values = dict(header, style='light', show_on='both')
    for field in ('image', 'animation'):
        if field in header:
            values[field] = base64.b64encode((ASSETS / 'header' / header[field]).read_bytes())
    if 'animation' in header:
        values['animation_filename'] = header['animation']
    return values


def run(env, apply=False, echo=print):
    """Add the headers that are missing. Returns their names."""
    Header = env['icon.home.header']
    added = []
    echo('\nApp headers')
    for header in HEADERS:
        name = header['name']
        there = Header.search([('name', '=ilike', name)], limit=1)
        if there:
            state = dict(Header._fields['state']._description_selection(env))[there.state]
            echo(f'  keep  "{there.name}": already there, left as it is ({state})')
            continue
        values = _values(header)
        # Tried without saving first, so that printing already says what is wrong.
        trial = Header.new(values)
        trial._validate_fields(['image', 'animation', 'top_color', 'bottom_color'])
        added.append(name)
        files = ', '.join(header[field] for field in ('image', 'animation') if field in header) or 'colours only'
        echo(f'  add   "{name}"  light, {header["top_color"]} to {header["bottom_color"]}, {files}  (switched off)')
        for line in (trial.warnings or '').splitlines():
            echo(f'          note: {line}')
        if apply:
            Header.create(values)
    if not added:
        echo('  Nothing to add.')
    return {'added': added}


if __name__ == '__main__':
    from _odoo_script import main
    main(__doc__.splitlines()[0], run)
