"""Demo activity for the iCON app: customers, sell requests, repairs, shop orders and notifications.

Run AFTER load_real_catalog.py, inside an Odoo shell (test databases only - never on production):

    ./odoo-bin shell -c odoo19.conf -d icon_preview --addons-path=...,/home/pravilal/odoo19/icon_mobile \
        < /home/pravilal/odoo19/icon_mobile/tools/load_demo_activity.py

Log in to the app with:
    customer  9876500001  (Anjali Nair - has orders, sell requests, repairs, notifications)
    staff     9123456789  (Rahul, pickup agent - has assigned pickups and repair jobs)
The script runs once per database (it skips if the demo customers already exist).
"""
import random
from datetime import timedelta

from odoo import fields

DEMO_REF = 'ICON-DEMO'

CUSTOMERS = [
    # name, phone, email, street, city, zip
    ('Anjali Nair', '9876500001', 'anjali.demo@example.com', 'TC 12/45, Beach Road', 'Alappuzha', '688012'),
    ('Vishnu Menon', '9876500002', 'vishnu.demo@example.com', 'Kaloor, Stadium Link Road', 'Kochi', '682017'),
    ('Fathima Rasheed', '9876500003', 'fathima.demo@example.com', 'Punnapra North', 'Alappuzha', '688004'),
    ('Arun Kumar', '9876500004', 'arun.demo@example.com', 'MG Road, Ravipuram', 'Kochi', '682016'),
    ('Sneha Pillai', '9876500005', 'sneha.demo@example.com', 'Kanjiramchira', 'Alappuzha', '688007'),
]


def _imei(rnd):
    digits = [3, 5] + [rnd.randint(0, 9) for _ in range(12)]
    total = sum(d if i % 2 == 0 else (d * 2 - 9 if d * 2 > 9 else d * 2) for i, d in enumerate(digits))
    return ''.join(map(str, digits)) + str((10 - total % 10) % 10)


def load(env):
    Partner = env['res.partner']
    if Partner.search_count([('ref', '=', DEMO_REF)]):
        print('Demo activity already loaded - skipping.')
        return
    rnd = random.Random(7)
    today = fields.Date.context_today(env.user)
    tomorrow = today + timedelta(days=1)
    kerala = env.ref('base.state_in_kl')
    portal = env.ref('base.group_portal')

    # ---------------- staff ----------------
    rahul = env['res.users'].search([('login', '=', 'agent.rahul')], limit=1)
    if not rahul:
        rahul = env['res.users'].create({'name': 'Rahul (Pickup Agent)', 'login': 'agent.rahul', 'password': 'agent123',
                                         'group_ids': [(6, 0, [env.ref('base.group_user').id])]})
    rahul.write({'phone': '+91 91234 56789', 'icon_is_staff': True})

    # ---------------- customers (portal users = app accounts) ----------------
    customers = {}
    for name, phone, email, street, city, zip_code in CUSTOMERS:
        partner = Partner.create({'name': name, 'phone': phone, 'email': email, 'street': street, 'city': city,
                                  'zip': zip_code, 'state_id': kerala.id, 'country_id': env.ref('base.in').id,
                                  'ref': DEMO_REF})
        env['res.users'].with_context(no_reset_password=True).create({
            'name': name, 'login': phone, 'partner_id': partner.id, 'group_ids': [(6, 0, [portal.id])]})
        customers[name.split()[0]] = partner

    def model(name):
        return env['icon.device.model'].search([('name', '=', name)], limit=1)

    def answers(variant, defects=(), screen=0, body=0, age=1):
        """Pick realistic answers: first option for yes/no questions, chosen index for condition questions."""
        opts = env['icon.buyback.option']
        for q in env['icon.buyback.question'].search([]):
            if q.question_type == 'single':
                index = {'screen': screen, 'body': body, 'age': age}.get(q.section, 0)
                if q.section == 'functional' and 'warranty' in q.name.lower():
                    index = 1  # "No" - no bonus
                opts |= q.option_ids[min(index, len(q.option_ids) - 1)]
            elif q.section == 'defects':
                opts |= q.option_ids.filtered(lambda o: any(d in o.name for d in defects))
        return opts

    def sell(customer, model_name, variant_index=0, mode='pickup', date=None, slot='09_12', defects=(), screen=0, body=0):
        variant = model(model_name).variant_ids.sorted('sequence')[variant_index]
        p = customer
        vals = {
            'partner_id': p.id, 'variant_id': variant.id, 'source': 'app', 'service_mode': mode,
            'option_ids': [(6, 0, answers(variant, defects, screen, body).ids)],
            'phone': p.phone, 'email': p.email, 'street': p.street, 'city': p.city, 'zip': p.zip, 'state_id': kerala.id,
            'payout_method': 'upi', 'upi_id': f"{p.name.split()[0].lower()}@okaxis",
        }
        if mode == 'pickup':
            vals.update(pickup_date=date or tomorrow, pickup_slot=slot)
        else:
            vals['store_id'] = env['icon.store'].search([], limit=1).id
        order = env['icon.buyback.order'].create(vals)
        order.message_subscribe(partner_ids=p.ids)
        return order

    def inspect(order, extra_defect=None):
        order.agent_id = rahul
        if order.state == 'new':
            order.action_schedule()
        order.imei = _imei(rnd)
        order.action_start_inspection()
        if extra_defect:
            found = env['icon.buyback.option'].search([('name', 'ilike', extra_defect)], limit=1)
            order.inspection_option_ids = order.inspection_option_ids | found
        order.action_inspect()

    # Sell requests - one of every status
    a1 = sell(customers['Anjali'], 'iPhone 13', 1, date=today, slot='15_18', defects=('Battery health',))
    a1.agent_id = rahul
    a1.action_schedule()                                                      # scheduled today -> Rahul
    a2 = sell(customers['Anjali'], 'Galaxy S22', 0, date=today - timedelta(days=6), screen=1)
    inspect(a2)
    a2.action_create_purchase()
    a2.write({'payout_reference': 'UTR4512098834'})
    a2.action_mark_paid()                                                     # paid
    sell(customers['Anjali'], 'OnePlus 11', 1, date=tomorrow, slot='12_15', body=1)   # new, unassigned
    sell(customers['Vishnu'], 'iPhone 14 Pro', 0, date=today, slot='18_21')          # new, unassigned today
    f1 = sell(customers['Fathima'], 'Pixel 8', 0, date=today, slot='12_15', screen=1)
    inspect(f1, extra_defect='Speaker')                                       # inspected (price dropped)
    r1 = sell(customers['Arun'], 'Galaxy S23', 1, date=today - timedelta(days=1), defects=('Back camera',))
    inspect(r1)
    r1.action_create_purchase()                                               # collected, payout pending
    s1 = sell(customers['Sneha'], 'iPhone 12', 0, date=tomorrow)
    s1.action_cancel()                                                        # cancelled
    sell(customers['Sneha'], 'Galaxy A55 5G', 1, mode='store')                # store drop-off, unassigned

    # ---------------- repairs ----------------
    def repair(customer, model_name, issue_names, mode='doorstep', date=None, slot='12_15', note=None):
        m = model(model_name)
        prices = m.repair_price_ids.filtered(lambda pr: pr.issue_id.name in issue_names)
        p = customer
        booking = env['icon.repair.booking'].create({
            'partner_id': p.id, 'model_id': m.id, 'source': 'app', 'service_mode': mode,
            'store_id': env['icon.store'].search([], limit=1).id if mode == 'store' else False,
            'booking_date': date or tomorrow, 'booking_slot': slot, 'customer_note': note,
            'phone': p.phone, 'email': p.email, 'street': p.street, 'city': p.city, 'zip': p.zip, 'state_id': kerala.id,
            'line_ids': [(0, 0, {'repair_price_id': pr.id, 'issue_id': pr.issue_id.id, 'price': pr.price,
                                 'warranty_months': pr.warranty_months}) for pr in prices],
        })
        booking.message_subscribe(partner_ids=p.ids)
        return booking

    b1 = repair(customers['Anjali'], 'iPhone 13', ['Screen Replacement'], date=today, slot='09_12',
                note='Dropped it, top corner cracked and touch not working at the top.')
    b1.technician_id = rahul
    b1.action_confirm()
    b1.imei = _imei(rnd)
    b1.action_start()                                                         # repairing
    b2 = repair(customers['Anjali'], 'iPhone 12', ['Battery Replacement'], mode='store',
                date=today - timedelta(days=20))
    b2.technician_id = rahul
    b2.action_confirm()
    b2.action_start()
    b2.action_ready()
    b2.action_done()
    b2.done_date = fields.Datetime.now() - timedelta(days=20)                 # delivered, warranty running
    repair(customers['Vishnu'], 'Galaxy S23 Ultra', ['Charging Port Repair'], date=tomorrow, slot='15_18',
           note='Charges only at a certain angle.')                          # booked, unassigned
    b4 = repair(customers['Fathima'], 'Pixel 7a', ['Battery Replacement', 'Back Panel Replacement'], date=today)
    b4.technician_id = rahul
    b4.action_confirm()                                                       # confirmed today
    b5 = repair(customers['Arun'], 'OnePlus 12', ['Back Camera Repair'], mode='pickup', date=today - timedelta(days=2))
    b5.technician_id = rahul
    b5.action_confirm()
    b5.action_start()
    b5.action_ready()                                                         # ready for delivery

    # ---------------- shop orders ----------------
    website = env['website'].get_current_website()
    in_stock = env['product.product'].search([('is_refurbished', '=', True), ('qty_available', '>', 0)])

    def pick(name_part):
        return in_stock.filtered(lambda p: name_part in p.display_name)[:1] or in_stock[:1]

    so1 = env['sale.order'].create({
        'partner_id': customers['Anjali'].id, 'website_id': website.id, 'client_order_ref': 'iCON App',
        'note': 'Cash on delivery', 'order_line': [(0, 0, {'product_id': pick('iPhone 15').id, 'product_uom_qty': 1})]})
    so1.action_confirm()                                                      # confirmed COD order
    env['sale.order'].create({
        'partner_id': customers['Anjali'].id, 'website_id': website.id, 'client_order_ref': 'iCON App',
        'require_payment': True,
        'order_line': [(0, 0, {'product_id': pick('Pixel').id, 'product_uom_qty': 1})]})  # awaiting payment
    so3 = env['sale.order'].create({
        'partner_id': customers['Vishnu'].id, 'website_id': website.id, 'client_order_ref': 'iCON App',
        'note': 'Cash on delivery', 'order_line': [(0, 0, {'product_id': pick('Galaxy').id, 'product_uom_qty': 1})]})
    so3.action_confirm()

    # ---------------- marketing notification ----------------
    env['icon.mobile.notification'].notify(
        customers['Anjali'] | customers['Vishnu'] | customers['Fathima'],
        'Weekend exchange offer',
        'Get an extra Rs 2,000 when you sell your old phone and buy a refurbished iPhone this weekend.')

    env.cr.commit()
    print('Demo activity loaded:', {
        'customers': len(customers),
        'sell_requests': env['icon.buyback.order'].search_count([('partner_id.ref', '=', DEMO_REF)]),
        'repairs': env['icon.repair.booking'].search_count([('partner_id.ref', '=', DEMO_REF)]),
        'shop_orders': env['sale.order'].search_count([('partner_id.ref', '=', DEMO_REF)]),
        'notifications': env['icon.mobile.notification'].search_count([('partner_id.ref', '=', DEMO_REF)]),
    })


if 'env' in globals():
    load(env)
