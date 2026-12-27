#!/bin/bash
# Writes the secrets into odoo.conf when the container starts, then hands over
# to the official entrypoint. Nothing secret is baked into the image.
set -e

: "${ODOO_ADMIN_PASSWORD:?Set ODOO_ADMIN_PASSWORD in .env}"
if [ "$ODOO_ADMIN_PASSWORD" = "admin" ]; then
    echo "ODOO_ADMIN_PASSWORD must not be 'admin'." >&2
    exit 1
fi

python3 - "${ODOO_CONF_TEMPLATE:-/etc/odoo/odoo.conf.template}" "${ODOO_RC:-/etc/odoo/odoo.conf}" <<'PY'
import os
import re
import sys

from passlib.context import CryptContext

template, target = sys.argv[1:]
database = os.environ.get('ODOO_DB_NAME') or 'icon_native_dev'
if not re.fullmatch(r'[A-Za-z0-9_-]+', database):
    sys.exit('ODOO_DB_NAME may only contain letters, digits, _ and -.')
workers = int(os.environ.get('ODOO_WORKERS') or 0)
lines = [open(template).read().rstrip(), f'db_name = {database}', f'dbfilter = ^{database}$', f'workers = {workers}',
         'admin_passwd = ' + CryptContext(['pbkdf2_sha512']).hash(os.environ['ODOO_ADMIN_PASSWORD'])]
for option, variable in (('db_host', 'HOST'), ('db_port', 'PORT'), ('db_user', 'USER'), ('db_password', 'PASSWORD')):
    if os.environ.get(variable):
        lines.append(f'{option} = {os.environ[variable]}')
with open(target, 'w') as out:
    out.write('\n'.join(lines) + '\n')
os.chmod(target, 0o600)
PY

unset ODOO_ADMIN_PASSWORD
exec "${ODOO_ENTRYPOINT:-/entrypoint.sh}" "$@"
