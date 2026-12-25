"""Set an Odoo company up for Indian GST. Run it once, on the production database, before the first invoice.

    ICON_GSTIN=32ABCDE1234F1Z5 odoo shell -c odoo.conf -d <database> --no-http < ops/setup_india_gst.py

It sets the company to India and INR, loads the Indian chart of accounts with its GST taxes and
fiscal positions, makes 18% GST the default and treats shop prices as including GST, which is what
the app shows its customers. It stops if the company already has journal entries: Odoo cannot change
the chart of accounts under existing books.

Ask your accountant before using it: second-hand phones can fall under the GST margin scheme, which
is calculated differently and which this script does not set up.
"""
import os


def setup(env):
    company = env.company
    gstin = (os.environ.get('ICON_GSTIN') or '').strip().upper()
    if len(gstin) != 15 or not gstin[:2].isdigit():
        raise SystemExit('Set ICON_GSTIN to the 15 character GSTIN of the company.')
    if env['account.move'].search_count([('company_id', '=', company.id)]):
        raise SystemExit(f'{company.name} already has journal entries. Start from a new database for production.')
    state = env['res.country.state'].search([
        ('country_id.code', '=', 'IN'), ('l10n_in_tin', '=', gstin[:2])], limit=1)
    if not state:
        raise SystemExit(f'No Indian state has the GST code {gstin[:2]}.')
    inr = env.ref('base.INR')
    inr.active = True
    company.partner_id.write({'country_id': env.ref('base.in').id, 'state_id': state.id})
    company.write({'currency_id': inr.id, 'account_fiscal_country_id': env.ref('base.in').id})
    # Orders take their currency from the price list, not from the company.
    env['product.pricelist'].with_context(active_test=False).search([
        ('company_id', 'in', (False, company.id))]).write({'currency_id': inr.id})
    env['account.chart.template'].try_loading('in', company=company, install_demo=False)
    company.write({'vat': gstin})
    if 'l10n_in_is_gst_registered' in company._fields:
        company.l10n_in_is_gst_registered = True
    tax = env['account.tax'].search([
        ('company_id', '=', company.id), ('type_tax_use', '=', 'sale'), ('amount_type', '=', 'group'),
        ('name', 'ilike', '18%'), ('tax_group_id.name', 'not ilike', 'IGST')], order='sequence, id', limit=1)
    if not tax:
        raise SystemExit('The 18% GST sales tax was not found after loading the Indian chart of accounts.')
    company.write({'account_sale_tax_id': tax.id, 'account_price_include': 'tax_included'})
    if not env['account.journal'].search_count([('type', '=', 'cash'), ('company_id', '=', company.id)]):
        # Cash payouts for bought phones are booked from here.
        env['account.journal'].create({'name': 'Cash', 'code': 'CSH1', 'type': 'cash', 'company_id': company.id})
    phones = env['product.template'].search([('phone_type', '!=', False)])
    phones.write({'taxes_id': [(6, 0, tax.ids)]})
    print(f'{company.name}: {state.name}, {gstin}, default sales tax {tax.name}, prices include tax, '
          f'{len(phones)} store phones updated.')


setup(env)  # noqa: F821 - provided by odoo shell
env.cr.commit()  # noqa: F821
