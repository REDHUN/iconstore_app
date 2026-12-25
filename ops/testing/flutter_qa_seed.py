"""Prepares the development database for a hands-on test of the app. Run through odoo shell.

Creates a staff account with a known password, keeps login codes visible in the app,
and reports how payments are set up. Changes nothing else.
"""
from odoo import Command

Users = env['res.users']  # noqa: F821 - provided by odoo shell
staff = Users.with_context(active_test=False).search([('login', '=', 'qa.staff')])
if not staff:
    staff = Users.with_context(no_reset_password=True).create({
        'name': 'QA Staff', 'login': 'qa.staff', 'phone': '9000000001',
        'group_ids': [Command.set([env.ref('base.group_user').id, env.ref('icon_base.group_icon_user').id])],  # noqa: F821
    })
staff.write({'active': True, 'password': 'QaStaff-2026'})
env['ir.config_parameter'].sudo().set_param('icon_mobile_api.otp_test_mode', '1')  # noqa: F821
provider = env['payment.provider'].sudo().search([('code', '=', 'razorpay')], limit=1)  # noqa: F821
key = provider.razorpay_key_id or ''
print('QA_STAFF_LOGIN qa.staff / QaStaff-2026 / phone 9000000001')
print('RAZORPAY state=%s key_kind=%s' % (provider.state, key[:9] if key.startswith('rzp_') else ('set' if key else 'missing')))
print('PUBLISHED_PHONES %s' % env['product.template'].search_count([('phone_type', '!=', False), ('is_published', '=', True)]))  # noqa: F821
env.cr.commit()  # noqa: F821
