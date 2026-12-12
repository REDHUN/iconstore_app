"""Load the real phone catalog (+ photos, repair prices, refurbished listings, sample stock) into an iCON database.

Run inside an Odoo shell where the icon_store modules are installed:

    ICON_TOOLS_DIR=/home/pravilal/odoo19/icon_mobile/tools \
    ./odoo-bin shell -c odoo19.conf -d <db> --addons-path=...,/home/pravilal/odoo19/icon_mobile \
        < /home/pravilal/odoo19/icon_mobile/tools/load_real_catalog.py

Set ICON_SAMPLE_STOCK=0 to skip creating sample IMEI units (do that on a production database).
The script is idempotent: re-running updates existing records instead of duplicating them.
"""
import base64
import json
import os
import random
import sys


def _luhn_imei(prefix):
    digits = [int(d) for d in prefix]
    total = 0
    for i, d in enumerate(digits):
        if i % 2 == 1:
            d *= 2
            d = d - 9 if d > 9 else d
        total += d
    return prefix + str((10 - total % 10) % 10)


def load(env, tools_dir, sample_stock=True):
    sys.path.insert(0, tools_dir)
    from real_catalog_data import PHONES, REPAIR_BASE, FLAT_REPAIRS

    img_dir = os.path.join(tools_dir, 'phone_images')
    credits = {}
    if os.path.exists(os.path.join(img_dir, 'credits.json')):
        with open(os.path.join(img_dir, 'credits.json'), encoding='utf-8') as fh:
            credits = json.load(fh)

    Brand = env['icon.device.brand']
    Model = env['icon.device.model'].with_context(active_test=False)
    Variant = env['icon.device.variant'].with_context(active_test=False)
    Price = env['icon.repair.price'].with_context(active_test=False)
    Template = env['product.template'].with_context(active_test=False)
    issues = {x: env.ref(f'icon_repair.issue_{x}') for x in REPAIR_BASE}
    attr_condition = env.ref('icon_refurb.product_attribute_condition')
    attr_storage = env.ref('icon_refurb.product_attribute_storage')
    attr_color = env.ref('icon_refurb.product_attribute_color')
    category = env.ref('icon_refurb.public_category_refurbished')
    warehouse = env['stock.warehouse'].search([('company_id', '=', env.company.id)], limit=1)
    rnd = random.Random(42)
    stats = dict(models=0, variants=0, images=0, repair=0, refurb=0, units=0, stores=0)

    # ---- service locations ----
    # Without these the app's store locator is empty and the store drop-off
    # options on sell and repair have nothing to offer, because /stores filters
    # on is_published. The demo records in icon_base cover this only on a
    # database installed with demo data, which a seeded environment is not, and
    # load_demo_activity.py already expects a store to exist.
    Store = env['icon.store']
    kerala = env.ref('base.state_in_kl', raise_if_not_found=False)
    for store_name, street, city, pin, phone_number in (
        ('iCON Alappuzha', 'Mullakkal Road', 'Alappuzha', '688011', '+91 90000 00001'),
        ('iCON Kochi', 'MG Road', 'Kochi', '682016', '+91 90000 00002'),
    ):
        if Store.search_count([('name', '=', store_name)]):
            continue
        Store.create({
            'name': store_name,
            'street': street,
            'city': city,
            'zip': pin,
            'state_id': kerala.id if kerala else False,
            'phone': phone_number,
        })
        stats['stores'] += 1

    for seq, phone in enumerate(PHONES):
        (key, brand_name, name, _wiki, year, launch, specs, variants, refurb_price, colours, tier) = phone
        os_, cpu, display, rear, front, battery = specs
        brand = Brand.search([('name', '=ilike', brand_name)], limit=1) or Brand.create({'name': brand_name})

        # ---- device model ----
        model = Model.search([('brand_id', '=', brand.id), ('name', '=ilike', name)], limit=1)
        vals = {
            'name': name, 'brand_id': brand.id, 'release_year': year, 'launch_price': launch,
            'os': os_, 'processor': cpu, 'display': display, 'rear_camera': rear, 'front_camera': front,
            'battery': battery, 'network': '5G' if year >= 2021 or key.startswith('iphone_12') else '4G',
            'is_published': True, 'active': True, 'is_popular': year >= 2023, 'sequence': seq,
        }
        image_b64 = None
        credit = credits.get(key)
        if credit and os.path.exists(os.path.join(img_dir, credit['file'])):
            with open(os.path.join(img_dir, credit['file']), 'rb') as fh:
                image_b64 = base64.b64encode(fh.read())
            vals['image_1920'] = image_b64
            stats['images'] += 1
        model = model.write(vals) and model if model else Model.create(vals)
        stats['models'] += 1

        # ---- RAM / storage variants with buyback prices ----
        for vseq, (ram, storage, buyback) in enumerate(variants):
            variant = Variant.search([('model_id', '=', model.id), ('storage', '=', storage), ('ram', '=', ram)], limit=1)
            vvals = {'model_id': model.id, 'ram': ram, 'storage': storage, 'buyback_base_price': buyback,
                     'sequence': vseq, 'active': True}
            variant.write(vvals) if variant else Variant.create(vvals)
            stats['variants'] += 1

        # ---- repair price list ----
        for issue_key, base in REPAIR_BASE.items():
            if issue_key in FLAT_REPAIRS:
                price = base - 1
            else:
                price = int(round(base * tier / 50.0) * 50 - 1)
            compare = int(round(price * 1.35 / 50.0) * 50 - 1)
            existing = Price.search([('model_id', '=', model.id), ('issue_id', '=', issues[issue_key].id),
                                     ('part_quality', '=', 'original')], limit=1)
            pvals = {'model_id': model.id, 'issue_id': issues[issue_key].id, 'part_quality': 'original',
                     'price': price, 'compare_price': compare, 'active': True}
            existing.write(pvals) if existing else Price.create(pvals)
            stats['repair'] += 1

        # ---- refurbished listing ----
        if not refurb_price:
            continue
        template = Template.search([('device_model_id', '=', model.id), ('is_refurbished', '=', True)], limit=1)
        storage_values = env['product.attribute.value']
        for _ram, storage, _bb in variants:
            value = env['product.attribute.value'].search(
                [('attribute_id', '=', attr_storage.id), ('name', '=', storage)], limit=1)
            storage_values |= value or env['product.attribute.value'].create(
                {'attribute_id': attr_storage.id, 'name': storage})
        colour_values = env['product.attribute.value'].search(
            [('attribute_id', '=', attr_color.id), ('name', 'in', [c.title() for c in colours])])
        condition_values = attr_condition.value_ids
        tvals = {
            'name': f"{model.display_name} (Refurbished)",
            'is_refurbished': True, 'device_model_id': model.id, 'type': 'consu', 'is_storable': True,
            'tracking': 'serial', 'sale_ok': True, 'purchase_ok': True, 'list_price': refurb_price,
            'new_price': launch, 'refurb_warranty_months': 12 if year >= 2023 else 6,
            'is_published': True, 'active': True, 'website_sequence': 1000 + seq,
            'public_categ_ids': [(4, category.id)],
            'description_ecommerce': (
                f"<p>Certified refurbished {model.display_name}. Fully tested with our 15-point quality check, "
                f"data wiped and ready to use. Comes with a charger and "
                f"{12 if year >= 2023 else 6} months iCON warranty.</p>"),
        }
        if image_b64:
            tvals['image_1920'] = image_b64
        if template:
            template.write(tvals)
        else:
            template = Template.create(tvals)
        lines = {line.attribute_id: line for line in template.attribute_line_ids}
        commands = []
        for attribute, values in ((attr_condition, condition_values), (attr_storage, storage_values),
                                  (attr_color, colour_values)):
            if attribute in lines:
                commands.append((1, lines[attribute].id, {'value_ids': [(6, 0, values.ids)]}))
            else:
                commands.append((0, 0, {'attribute_id': attribute.id, 'value_ids': [(6, 0, values.ids)]}))
        template.write({'attribute_line_ids': commands})

        # price extras: better condition / bigger storage cost more
        condition_pct = {'Fair': 0.0, 'Good': 0.06, 'Excellent': 0.12}
        storage_extra = {}
        base_bb = variants[0][2]
        for _ram, storage, bb in variants:
            storage_extra[storage] = round(max(bb - base_bb, 0) * 1.2, -2)
        for ptav in template.attribute_line_ids.product_template_value_ids:
            pav = ptav.product_attribute_value_id
            if pav.attribute_id == attr_condition:
                ptav.price_extra = round(refurb_price * condition_pct.get(pav.name, 0), -2)
            elif pav.attribute_id == attr_storage:
                ptav.price_extra = storage_extra.get(pav.name, 0)
            else:
                ptav.price_extra = 0
        stats['refurb'] += 1

        # ---- sample stock: a few graded IMEI units per listing ----
        if sample_stock and warehouse:
            products = template.product_variant_ids
            have = env['stock.quant'].search_count([('product_id', 'in', products.ids),
                                                    ('location_id', 'child_of', warehouse.lot_stock_id.id),
                                                    ('quantity', '>', 0)])
            if not have:
                grades = {'Fair': 'fair', 'Good': 'good', 'Excellent': 'excellent'}
                checks = env['icon.refurb.check'].search([])
                picks = rnd.sample(list(products), min(4, len(products)))
                for product in picks:
                    grade_name = product.product_template_attribute_value_ids.filtered(
                        lambda v: v.attribute_id == attr_condition).name
                    imei = _luhn_imei('35' + ''.join(str(rnd.randint(0, 9)) for _ in range(12)))
                    lot = env['stock.lot'].create({
                        'name': imei, 'product_id': product.id, 'company_id': env.company.id,
                        'refurb_grade': grades.get(grade_name, 'good'),
                        'battery_health': rnd.randint(86, 100) if grade_name == 'Excellent' else rnd.randint(80, 92),
                        'qc_check_ids': [(6, 0, checks.ids)],
                    })
                    lot.action_qc_pass()
                    env['stock.quant'].with_context(inventory_mode=True).create({
                        'product_id': product.id, 'location_id': warehouse.lot_stock_id.id,
                        'lot_id': lot.id, 'inventory_quantity': 1,
                    }).action_apply_inventory()
                    stats['units'] += 1

    env.cr.commit()
    print('iCON catalog loaded:', stats)
    return stats


if 'env' in globals():
    load(env, os.environ.get('ICON_TOOLS_DIR', '/home/pravilal/odoo19/icon_mobile/tools'),
         sample_stock=os.environ.get('ICON_SAMPLE_STOCK', '1') != '0')
