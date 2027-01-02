"""Is this database and server set up for real customers? Changes nothing.

    odoo shell -c odoo.conf -d <database> --no-http < ops/check_production.py

In Docker:

    docker compose exec -T odoo odoo shell -c /etc/odoo/odoo.conf -d <database> --no-http < ops/check_production.py
"""
import os
import shutil

from passlib.context import CryptContext

from odoo.tools import config


def check(env):
    param = env['ir.config_parameter'].sudo().get_param
    company = env.company
    results = []

    def need(ok, label, fix):
        results.append(bool(ok))
        print(('  ok    ' if ok else '  FIX   ') + label + ('' if ok else f'\n          {fix}'))

    crypt = CryptContext(['pbkdf2_sha512', 'plaintext'])
    print('\nAccess')
    need(not env['icon.mobile.otp']._is_test_mode() and param('icon_mobile_api.otp_test_mode', '0') != '1',
         'Login codes are not shown in API answers',
         'Set icon_mobile_api.otp_test_mode to 0 and remove ICON_OTP_TEST_MODE from the environment.')
    google = env['icon.mobile.google']
    need(google._project_id() or google._sms_login_is_on() and param('icon_mobile_api.sms_provider') == 'msg91',
         'Customers can log in, with Google or a code by SMS',
         'Set icon_mobile_api.firebase_project_id, or icon_mobile_api.sms_provider = msg91 and its keys.')
    if google._sms_login_is_on():
        need(param('icon_mobile_api.sms_provider') == 'msg91' and param('icon_mobile_api.msg91_auth_key')
             and param('icon_mobile_api.msg91_template_id'), 'Login codes are sent by SMS',
             'Set icon_mobile_api.sms_provider = msg91, msg91_auth_key and msg91_template_id.')
    env.cr.execute('SELECT login, password FROM res_users WHERE active AND password IS NOT NULL')
    weak = [login for login, hashed in env.cr.fetchall() if any(
        crypt.identify(hashed) and crypt.verify(guess, hashed) for guess in ('admin', 'demo', 'password', login))]
    need(not weak, 'No account has an obvious password', f'Change the password of: {", ".join(weak)}')
    need(not crypt.verify('admin', config['admin_passwd'] or 'admin'), 'The master password was changed',
         'Set ODOO_ADMIN_PASSWORD (Docker) or admin_passwd in odoo.conf.')
    need(not config['list_db'], 'The database manager is off', 'Set list_db = False.')
    admins = env.ref('icon_admin.group_icon_admin').all_user_ids.filtered(
        lambda u: u.active and not u.has_group('base.group_system'))
    need(admins, 'The shop has its own Business Administrator',
         'Create one, so that nobody runs the shop with the technical administrator.')

    print('\nServer')
    base_url = param('web.base.url') or ''
    need(base_url.startswith('https://') and 'localhost' not in base_url, f'Public address ({base_url})',
         'Set web.base.url to the https:// address customers use.')
    need(param('web.base.url.freeze'), 'The public address is fixed', 'Create the system parameter web.base.url.freeze = True.')
    need(os.name == 'nt' or config['workers'], 'Worker processes are on', 'Set ODOO_WORKERS to 2 x CPU cores + 1.')
    need(config['proxy_mode'], 'Runs behind a reverse proxy', 'Set proxy_mode = True behind HTTPS.')
    need(shutil.which('wkhtmltopdf') or config['bin_path'], 'PDF documents can be made', 'Install wkhtmltopdf 0.12.6.')
    need(env['ir.mail_server'].sudo().search_count([]) or config['smtp_server'] != 'localhost',
         'Outgoing mail', 'Add a mail server in Settings > Technical > Outgoing Mail Servers.')
    need(env['icon.admin.email']._is_configured(), 'The administrator gets e-mails about orders and requests',
         'Fill in Settings > E-mail Notifications > Notification settings (Brevo).')
    need(company.email, 'The company has an e-mail address', 'Mails are sent from it: set it on the company.')

    print('\nMoney')
    need(company.country_id.code == 'IN' and company.vat, f'GSTIN ({company.vat or "missing"})',
         'See ops/setup_india_gst.py.')
    need(company.chart_template == 'in', f'Indian chart of accounts (now: {company.chart_template})',
         'See ops/setup_india_gst.py. It needs a company without journal entries.')
    probe = env['res.partner'].new({
        'name': 'Probe', 'country_id': env.ref('base.in').id, 'state_id': company.state_id.id})
    position = env['account.fiscal.position'].with_company(company)._get_fiscal_position(probe)
    phone = env['product.template'].search([('phone_type', '!=', False), ('is_published', '=', True)], limit=1)
    taxes = position.map_tax(phone.taxes_id) if position else phone.taxes_id
    need(phone and any(t.amount or t.children_tax_ids for t in taxes),
         f'An Indian customer is charged GST (now: {", ".join(taxes.mapped("name")) or "no tax"}'
         f'{", fiscal position " + position.name if position else ""})', 'See ops/setup_india_gst.py.')
    lists = env['product.pricelist'].search([]).filtered(lambda p: p.currency_id.name != 'INR')
    need(company.currency_id.name == 'INR' and not lists, 'Orders are in rupees',
         f'Company currency: {company.currency_id.name}. Price lists in another currency: '
         f'{", ".join(lists.mapped("display_name")) or "none"}.')
    need(company.account_price_include == 'tax_included', 'Shop prices include GST',
         'Otherwise the app shows one price and charges a higher one.')
    provider = env['icon.razorpay']._provider()
    need(provider.state == 'enabled' and (provider.razorpay_key_id or '').startswith('rzp_live_'),
         'Razorpay takes real payments', 'Enter the live keys on the Razorpay payment provider and enable it.')
    need(provider.razorpay_webhook_secret, 'Razorpay webhook secret',
         f'In the Razorpay dashboard add the webhook {base_url}/payment/razorpay/webhook and copy its secret.')
    need(env['account.journal'].search_count([('type', '=', 'cash')])
         and env['account.journal'].search_count([('type', '=', 'bank')]),
         'Cash and bank journals for payouts', 'Create the missing journal, or payouts are not booked.')

    missing = results.count(False)
    print(f'\n{"READY" if not missing else "NOT READY"}: {results.count(True)} of {len(results)} checks passed.\n')


check(env)  # noqa: F821 - provided by odoo shell
