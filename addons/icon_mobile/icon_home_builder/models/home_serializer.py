"""Server-driven home page payload serializer for API and Odoo preview."""
import json

from odoo import api, fields, models
from odoo.fields import Domain
from odoo.http import request

from odoo.addons.icon_refurb.models.product_template import STOREFRONT_PHONE_TYPE_LABELS

from .home_constants import phone_types_for_layout
from odoo.addons.icon_mobile_api.controllers.base import (
    card_look,
    money,
    phone_type_label,
    free_to_sell,
    prefetch_free_to_sell,
    ser_colours,
    ser_brand,
    ser_product_card,
    ser_store_category,
)


def _safe_base_url():
    try:
        if request and getattr(request, 'httprequest', None):
            return request.httprequest.host_url.rstrip('/')
    except RuntimeError:
        pass
    return ''


def safe_image_url(record, field='image_512'):
    """A /web/image URL for one picture, or None.

    The size asked for may not exist on the model -- not every record that
    carries a picture inherits ``image.mixin``. Falling back to the original
    rather than reading a field that is not there is what keeps a missing size
    a smaller picture instead of a 500 on the published home page.
    """
    if not record:
        return None
    if field not in record._fields:
        field = 'image_1920' if 'image_1920' in record._fields else None
        if not field:
            return None
    # The smallest variant is the cheapest "is there a picture at all?" probe.
    check_field = field.replace('512', '128').replace('1024', '128') if ('512' in field or '1024' in field) else field
    if check_field not in record._fields:
        check_field = field
    if not record.with_context(bin_size=True)[check_field]:
        return None
    unique = ''
    if record.write_date:
        unique = fields.Datetime.to_string(record.write_date).replace(' ', '').replace(':', '').replace('-', '')
    base = _safe_base_url()
    suffix = f'?unique={unique}' if unique else ''
    return f'{base}/web/image/{record._name}/{record.id}/{field}{suffix}'


def _batch_battery_health(env, templates):
    """Pre-fetch max battery_health per product.template in one query to avoid N+1."""
    variant_to_tmpl = {}
    for tmpl in templates:
        for v in tmpl.product_variant_ids:
            variant_to_tmpl[v.id] = tmpl.id
    if not variant_to_tmpl:
        return {}
    groups = env['stock.lot'].sudo()._read_group([
        ('product_id', 'in', list(variant_to_tmpl)),
        ('battery_health', '>', 0),
    ], ['product_id'], ['battery_health:max'])
    result = {}
    for variant, health in groups:
        tid = variant_to_tmpl[variant.id]
        result[tid] = max(health, result.get(tid, 0))
    return result


def serialize_product(env, template, promo_label=None, battery_health_map=None, free=None):
    """Extend ser_product_card with real attributes, stock, battery health and savings."""
    base_url = _safe_base_url()
    if free is None:
        free = free_to_sell(template)
    data = ser_product_card(template, free=free) if base_url else {
        'id': template.id,
        'name': template.name,
        'image': safe_image_url(template),
        'price': money(template.list_price),
        'new_price': money(template.new_price),
        'phone_type': template.phone_type,
        'phone_type_label': phone_type_label(template),
        'saving_pct': template.refurb_saving_pct,
        'warranty_months': template.refurb_warranty_months,
        'brand': template.device_model_id.brand_id.name or None,
        'variant_count': len(template.product_variant_ids),
        'variant_id': (template.product_variant_ids.id
                       if len(template.product_variant_ids) == 1 else None),
        'in_stock': free > 0,
        'qty_available': int(free),
        'colors': ser_colours(template),
        **card_look(template),
    }
    storage = None
    ram = None
    condition = None
    for line in template.attribute_line_ids:
        attr_name = (line.attribute_id.name or '').strip().lower()
        values = line.value_ids.mapped('name')
        if not values:
            continue
        if 'storage' in attr_name and not storage:
            storage = values[0]
        elif 'ram' in attr_name and not ram:
            ram = values[0]
        elif 'condition' in attr_name and not condition:
            condition = values[-1] if len(values) == 1 else ', '.join(values)

    # Real battery health from available passed QC serial lots (only if genuinely recorded)
    battery_health = None
    if battery_health_map is not None:
        battery_health = battery_health_map.get(template.id)
    elif template.product_variant_ids:
        lots = env['stock.lot'].sudo().search([
            ('product_id', 'in', template.product_variant_ids.ids),
            ('battery_health', '>', 0),
        ], order='battery_health desc', limit=1)
        if lots:
            battery_health = lots[0].battery_health

    savings_amount = 0.0
    if template.new_price and template.list_price and template.new_price > template.list_price:
        savings_amount = money(template.new_price - template.list_price)

    rating = None
    rating_count = None
    if 'rating_avg' in template._fields and (template.rating_avg or 0) > 0:
        rating = round(float(template.rating_avg), 1)
        if 'rating_count' in template._fields:
            rating_count = int(template.rating_count or 0)

    data.update({
        'storage': storage,
        'ram': ram,
        'condition_label': condition or phone_type_label(template),
        'battery_health': battery_health,
        'savings_amount': savings_amount,
        'in_stock': free > 0,
        'qty_available': int(free),
        'rating': rating,
        'rating_count': rating_count,
        'promo_label': promo_label or None,
    })
    return data


def serialize_products(env, templates, promo_map=None):
    """Serialize an ordered page with shared variant, stock and ORM prefetches."""
    if not templates:
        return []
    templates = env['product.template'].sudo().browse([p.id for p in templates])
    health = _batch_battery_health(env, templates)
    labels = promo_map or {}
    # One batched computation of free stock for every variant on the page, in
    # the reader's own context -- the warehouse scoping, and any lot, owner or
    # date in context, are the ones the product page and the checkout use, so
    # all three agree on what is available.
    per_variant = prefetch_free_to_sell(templates)
    quantities = {p.id: free_to_sell(p, per_variant) for p in templates}
    return [serialize_product(env, p, labels.get(p.id), health, quantities.get(p.id)) for p in templates]


def _allows(template, phone_types):
    """Whether a hand-picked phone belongs on a layout scoped to these types."""
    return not phone_types or template.phone_type in phone_types


class _HomeCards:
    """Resolve each distinct product once, keeping labels and ranks per placement."""

    def __init__(self, env):
        self.env = env
        self.placements = {}

    def add(self, template, promo_label=None):
        card = {'id': template.id, 'name': template.name, 'promo_label': promo_label or None}
        self.placements.setdefault(template.id, []).append(card)
        return card

    def resolve(self):
        templates = self.env['product.template'].sudo().browse(list(self.placements))
        for data in serialize_products(self.env, templates):
            data.pop('promo_label')
            for card in self.placements[data['id']]:
                card.update(data)


#: What each widget needs before it draws anything, read off
#: ``home_section_renderer.dart`` and the widgets it calls.
#:
#: The serializer cannot simply drop these sections instead: ``search_bar`` is
#: drawn by the app, so it must stay in the payload even while it is empty
#: here. That is why "in the payload" is not the same claim as "a customer sees
#: it", and why the builder needs this function to tell the difference.
DRAWN_FROM_ITEMS = (
    'banner_carousel', 'mixed_category_grid', 'budget_grid',
    'brand_grid', 'condition_grid', 'video_carousel', 'trust_benefits', 'trust_indicators',
    'promotional_strip', 'large_promo_banner', 'quality_checks', 'service_links',
)
DRAWN_FROM_PRODUCTS = (
    'product_carousel', 'compact_product_carousel', 'recommended_products',
    'product_grid', 'ranked_product_list', 'editorial_featured_collection',
)
#: Filled on the customer's own phone, so the server cannot tell.
DRAWN_ON_THE_PHONE = ('search_bar',)


def resolved_draws_something(sec):
    """Whether a customer would see anything for this *resolved* payload section."""
    sec_type = sec.get('type')
    items = sec.get('items') or []
    products = sec.get('products') or []
    if sec_type in DRAWN_ON_THE_PHONE:
        return True
    if sec_type in DRAWN_FROM_ITEMS:
        return bool(items)
    if sec_type in DRAWN_FROM_PRODUCTS:
        return bool(products)
    if sec_type == 'announcement_strip':
        return bool((sec.get('title') or '').strip() or items)
    if sec_type == 'featured_product':
        return bool(items or products)
    if sec_type == 'countdown_sale':
        return bool(products or (sec.get('campaign') or {}).get('banner'))
    return True


class IconHomeBuilderSerializer(models.AbstractModel):
    _name = 'icon.home.builder.serializer'
    _description = 'iCON Home Builder Payload Serializer'

    def _banner_action(self, banner):
        action = banner.action or 'products'
        result = {'type': action}
        if action == 'collection' and banner.collection_id:
            result['target_id'] = banner.collection_id.id
            result['title'] = banner.headline or banner.collection_id.name
        elif action == 'category' and banner.category_id:
            result['target_id'] = banner.category_id.id
            result['title'] = banner.headline or banner.category_id.name
            if banner.category_id.phone_type:
                result['phone_type'] = banner.category_id.phone_type
        elif action == 'brand' and banner.brand_id:
            result['target_id'] = banner.brand_id.id
            result['title'] = banner.headline or banner.brand_id.name
        elif action == 'product' and banner.product_tmpl_id:
            result['target_id'] = banner.product_tmpl_id.id
            result['title'] = banner.headline or banner.product_tmpl_id.name
        elif action == 'price_range':
            result['title'] = banner.headline or 'Phones'
            if banner.min_price:
                result['min_price'] = banner.min_price
            if banner.max_price:
                result['max_price'] = banner.max_price
        elif action == 'condition':
            result['title'] = banner.headline or 'Phones'
            if banner.phone_type:
                result['phone_type'] = banner.phone_type
        elif action == 'search':
            result['query'] = banner.search_query or ''
        elif action == 'screen':
            result['screen'] = banner.app_screen or 'store'
        elif action == 'url':
            result['url'] = banner.url or ''
        return result

    def _serialize_banner(self, banner, hero_card=False):
        image_only = banner.banner_type == 'image'
        # 512 is enough for the cut-out beside the words on a text banner. On a
        # hero card the same picture fills most of the screen, and is too soft.
        img_field = 'image_1024' if (hero_card or image_only or banner.placement in ('promo_strip', 'large_promo')) else 'image_512'
        img = safe_image_url(banner.media_id, img_field) if banner.media_id else safe_image_url(banner, img_field)
        return {
            'id': banner.id,
            'type': banner.banner_type,
            'placement': banner.placement,
            'badge': banner.badge or None,
            'headline': banner.headline or None,
            'subtitle': banner.subtitle or None,
            'cta_label': banner.cta_label or None,
            'starting_price': money(banner.starting_price) if banner.starting_price else None,
            'image_url': img,
            'image': img,
            'image_fit': banner.image_fit,
            'bg_color': banner.bg_color or None,
            'bg_color_end': banner.bg_color_end or None,
            'text_color': banner.text_color or None,
            'action': self._banner_action(banner),
        }

    def _serialize_category(self, cat):
        img = safe_image_url(cat, 'image_512')
        return {
            'id': cat.id,
            'name': cat.name,
            'subtitle': cat.subtitle or None,
            'phone_type': cat.phone_type or None,
            'image_url': img,
            'image': img,
            'color': cat.color or None,
            'action': {
                'type': 'category',
                'target_id': cat.id,
                'title': cat.name,
                **({'phone_type': cat.phone_type} if cat.phone_type else {}),
            },
        }

    def _serialize_brand(self, brand):
        logo = safe_image_url(brand, 'logo')
        return {
            'id': brand.id,
            'name': brand.name,
            'logo': logo,
            'image_url': logo,
            'action': {'type': 'brand', 'target_id': brand.id, 'title': brand.name},
        }

    def _tile_glow(self, brand, category):
        """The light behind a category tile: its brand's, when it is about one brand.

        A category covering several brands has no single colour to take, and
        picking the first would tint "Flagships" as if it were Apple's.
        """
        if not brand and category and len(category.brand_ids) == 1:
            brand = category.brand_ids
        return (brand.app_glow or None) if brand else None

    #: The three conditions a shopper chooses between, in the order they are
    #: shown. The keys are ``phone_type`` on product.template; the selection
    #: labels there are what staff pick from in Odoo and are left alone. The
    #: titles below are the storefront's own wording, taken from the
    #: shared label table rather than spelled out again here, so a tile and
    #: the badge on the cards behind it cannot disagree.
    CONDITION_TILES = (
        ('new', STOREFRONT_PHONE_TYPE_LABELS['new'], 'Factory sealed', '#EEF4FF'),
        ('refurbished', STOREFRONT_PHONE_TYPE_LABELS['refurbished'],
         'Quality tested & certified', '#EAF7F0'),
    )

    def _resolve_condition_tiles(self, phone_types=None):
        """The Shop by Condition tiles, built from ``phone_type``.

        Always every tile the layout is allowed to show, whatever the catalog
        holds at the moment, so the row reads as a complete choice and the
        section can never resolve to nothing. ``count`` carries how many
        published phones are behind each tile, which lets the app label or
        de-emphasise an empty one without another request.

        ``phone_types`` is the Store tab's own scope: a Brand New tab must not
        offer a tile that walks the shopper into refurbished stock.
        """
        tiles = [
            row for row in self.CONDITION_TILES
            if not phone_types or row[0] in phone_types
        ]
        if not tiles:
            return []
        counts = {
            row[0]: row[1]
            for row in self.env['product.template']._read_group(
                [('is_published', '=', True), ('sale_ok', '=', True),
                 ('phone_type', 'in', [key for key, _t, _s, _c in tiles])],
                groupby=['phone_type'], aggregates=['__count'])
            if row[0]
        }
        return [{
            'id': key,
            'phone_type': key,
            'title': title,
            'subtitle': subtitle,
            'bg_color': bg_color,
            'count': counts.get(key, 0),
            'action': {'type': 'condition', 'phone_type': key, 'title': title},
        } for key, title, subtitle, bg_color in tiles]

    def _is_in_schedule(self, date_start_str, date_end_str, now):
        if date_start_str:
            dt_start = fields.Datetime.to_datetime(date_start_str)
            if dt_start and dt_start > now:
                return False
        if date_end_str:
            dt_end = fields.Datetime.to_datetime(date_end_str)
            if dt_end and dt_end < now:
                return False
        return True

    def _resolve_section_products(self, sec_snap, limit, cards, phone_types=None):
        Product = self.env['product.template'].sudo()
        Collection = self.env['icon.product.collection'].sudo()
        col_id = sec_snap.get('collection_id')
        if col_id:
            collection = Collection.browse(col_id).exists()
            if collection and collection.active and collection.is_published:
                prods, total, promo_map = collection.resolve_products(
                    limit=limit, phone_types=phone_types,
                )
                return [
                    cards.add(p, promo_map.get(p.id))
                    for p in prods
                ], total
        product_ids = sec_snap.get('product_ids') or []
        if product_ids:
            website = self.env['website'].sudo().get_current_website()
            # A hand-picked list is scoped too: a phone pinned to a section by
            # an admin is still the wrong phone if it is sealed stock on the
            # Renewed tab.
            domain = Domain([
                ('id', 'in', product_ids),
                ('phone_type', 'in', phone_types or ('new', 'refurbished')),
                ('sale_ok', '=', True),
                ('is_published', '=', True),
            ])
            if website:
                domain &= Domain(website.website_domain())
            prods = Product.search(domain)
            by_id = {p.id: p for p in prods}
            ordered = [by_id[pid] for pid in product_ids if pid in by_id]
            sliced = ordered[:limit]
            return [cards.add(p) for p in sliced], len(ordered)
        return [], 0

    def _resolve_recommended_products(self, limit, cards, phone_types=None):
        """Rule-based recommendations using real catalog popularity & savings."""
        Collection = self.env['icon.product.collection'].sudo()
        best = Collection.search([('auto_preset', '=', 'best_selling'), ('is_published', '=', True)], limit=1)
        if best:
            prods, total, promo_map = best.resolve_products(
                limit=limit, phone_types=phone_types,
            )
            if prods:
                return [cards.add(p, promo_map.get(p.id)) for p in prods], total
        Product = self.env['product.template'].sudo()
        website = self.env['website'].sudo().get_current_website()
        domain = Domain([
            ('phone_type', 'in', phone_types or ('new', 'refurbished')),
            ('sale_ok', '=', True),
            ('is_published', '=', True),
        ])
        if website:
            domain &= Domain(website.website_domain())
        prods = Product.search(domain, order='website_sequence asc, id desc', limit=limit)
        total = Product.search_count(domain)
        return [cards.add(p) for p in prods], total

    def _resolve_item_image(self, records, item_snap, field='image_512'):
        media_id = item_snap.get('media_id')
        if media_id:
            media = records['media_id'].get(media_id)
            if media:
                return safe_image_url(media, field)
        item_id = item_snap.get('id')
        if item_snap.get('has_image') and item_id:
            item_rec = records['item_image'].get(item_id)
            if item_rec:
                return safe_image_url(item_rec, field)
        return None

    def resolve_snapshot(self, snapshot, is_preview=False):
        now = fields.Datetime.now()
        # Which phones this layout is allowed to show. The Store's two tabs are
        # two layouts, and each is scoped here rather than in every collection
        # an admin might attach: a Brand New tab cannot leak refurbished stock
        # even when the collection behind a section has no condition rule.
        phone_types = phone_types_for_layout(snapshot.get('layout_key'))
        Banner = self.env['icon.store.banner'].sudo()
        Category = self.env['icon.store.category'].sudo()
        Brand = self.env['icon.device.brand'].sudo()
        Campaign = self.env['icon.home.campaign'].sudo()
        Product = self.env['product.template'].sudo()

        sections = snapshot.get('sections', [])
        items = [item for section in sections for item in section.get('items') or []]

        def indexed(model, ids):
            records = model.browse(list(dict.fromkeys(i for i in ids if i))).exists()
            return {record.id: record for record in records}

        # Keep prefetch groups together even when the same related record
        # appears in several sections. Missing/deleted draft records stay absent.
        records = {
            'media_id': indexed(self.env['icon.home.media'].sudo(),
                                [row.get('media_id') for row in sections + items]),
            'item_image': indexed(self.env['icon.home.section.item'].sudo(),
                                  [row.get('id') for row in items if row.get('has_image')]),
            'section_image': indexed(self.env['icon.home.section'].sudo(),
                                     [row.get('id') for row in sections if row.get('has_image')]),
            'product_id': indexed(Product, [row.get('product_id') for row in items] +
                                  [row.get('featured_product_id') for row in sections]),
            'category_id': indexed(Category, [row.get('category_id') for row in items]),
            'brand_id': indexed(Brand, [row.get('brand_id') for row in items]),
            'banner_id': indexed(Banner, [row.get('banner_id') for row in items]),
            'campaign_id': indexed(Campaign, [row.get('campaign_id') for row in sections]),
        }
        cards = _HomeCards(self.env)
        resolved_sections = []
        for sec in sections:
            if not is_preview and not self._is_in_schedule(sec.get('date_start'), sec.get('date_end'), now):
                continue

            campaign_data = None
            campaign_id = sec.get('campaign_id')
            if campaign_id:
                camp = records['campaign_id'].get(campaign_id)
                if not camp or not camp.active:
                    continue
                if not is_preview and not camp.is_live:
                    continue
                campaign_data = {
                    'id': camp.id,
                    'name': camp.name,
                    'badge_text': camp.badge_text or None,
                    'discount_label': camp.discount_label or None,
                    'bg_color': camp.bg_color or None,
                    'text_color': camp.text_color or None,
                    'date_start': fields.Datetime.to_string(camp.date_start) if camp.date_start else None,
                    'date_end': fields.Datetime.to_string(camp.date_end) if camp.date_end else None,
                    'banner': self._serialize_banner(camp.banner_id) if camp.banner_id else None,
                }
                if not sec.get('collection_id') and camp.collection_id:
                    sec = dict(sec, collection_id=camp.collection_id.id)

            sec_type = sec.get('type')
            cfg = dict(sec.get('config') or {})
            limit = int(cfg.get('limit') or 10)
            items_out = []
            products_out = []
            total_products = 0
            display_style = cfg.get('display_style')

            # Section-level image if present
            section_image = None
            if sec.get('media_id'):
                media = records['media_id'].get(sec['media_id'])
                if media:
                    section_image = safe_image_url(media, 'image_1024')
            elif sec.get('has_image') and sec.get('id'):
                sec_rec = records['section_image'].get(sec['id'])
                if sec_rec:
                    section_image = safe_image_url(sec_rec, 'image_1024')

            if sec_type == 'banner_carousel':
                banner_ids = sec.get('banner_ids') or []
                if banner_ids:
                    domain = Domain('id', 'in', banner_ids)
                    if not is_preview:
                        domain &= Banner._live_domain()
                    banners = Banner.search(domain)
                    by_id = {b.id: b for b in banners}
                    items_out = [
                        self._serialize_banner(by_id[bid], hero_card=display_style == 'hero_card')
                        for bid in banner_ids if bid in by_id
                    ]
                for item in sec.get('items', []):
                    img = self._resolve_item_image(records, item, 'image_1024')
                    items_out.append({
                        'id': item.get('id'),
                        'type': 'image' if img and not item.get('title') else 'content',
                        'badge': item.get('badge_text'),
                        'headline': item.get('title'),
                        'subtitle': item.get('subtitle'),
                        'cta_label': item.get('cta_label'),
                        'image_url': img,
                        'image': img,
                        'image_fit': 'cover',
                        'bg_color': item.get('bg_color'),
                        'bg_color_end': item.get('bg_color_end'),
                        'text_color': item.get('text_color'),
                        'action': item.get('action') or {'type': 'none'},
                    })
                if not items_out:
                    continue

            elif sec_type in (
                'product_carousel',
                'compact_product_carousel',
                'product_grid',
                'ranked_product_list',
                'countdown_sale',
            ):
                products_out, total_products = self._resolve_section_products(
                    sec, limit, cards, phone_types,
                )
                if sec_type == 'ranked_product_list':
                    ranks = self.env['icon.product.collection'].sudo()._sales_ranks(phone_types)
                    for idx, prod in enumerate(products_out, start=1):
                        prod['rank'] = idx
                        prod['sales_rank'] = ranks.get(prod['id'])
                if not products_out and sec_type != 'countdown_sale':
                    continue

            elif sec_type == 'editorial_featured_collection':
                featured_id = sec.get('featured_product_id')
                products_out, total_products = self._resolve_section_products(
                    sec, max(limit, 3), cards, phone_types,
                )
                if featured_id:
                    feat_tmpl = records['product_id'].get(featured_id)
                    if (feat_tmpl and feat_tmpl.is_published and feat_tmpl.sale_ok
                            and _allows(feat_tmpl, phone_types)):
                        feat_data = cards.add(feat_tmpl)
                        products_out = [feat_data] + [p for p in products_out if p.get('id') != feat_tmpl.id]
                        products_out = products_out[:max(limit, 3)]
                        total_products = max(total_products, len(products_out))
                if not products_out:
                    continue

            elif sec_type == 'recommended_products':
                products_out, total_products = self._resolve_recommended_products(
                    limit, cards, phone_types,
                )
                if not products_out:
                    continue

            elif sec_type == 'mixed_category_grid':
                raw_items = sec.get('items') or []
                # A feature tile is all picture; an ordinary one holds a small cut-out.
                tile_image = 'image_1024' if display_style == 'feature' else 'image_512'
                if raw_items:
                    for item in raw_items:
                        cat = records['category_id'].get(item.get('category_id'))
                        brand = records['brand_id'].get(item.get('brand_id'))
                        img = self._resolve_item_image(records, item, tile_image) or (safe_image_url(cat, tile_image) if cat else None)
                        action = item.get('action') or {}
                        if action.get('type') in (None, 'none') and cat:
                            action = self._serialize_category(cat)['action']
                        items_out.append({
                            'id': item.get('id'),
                            'title': item.get('title') or (cat.name if cat else None),
                            'subtitle': item.get('subtitle') or (cat.subtitle if cat else None),
                            'image_url': img,
                            'bg_color': item.get('bg_color') or (cat.color if cat else '#F4F4F2'),
                            'text_color': item.get('text_color'),
                            'row_group': item.get('row_group', 1),
                            'col_span': item.get('col_span', 1),
                            'tile_size': item.get('tile_size', 'medium'),
                            'aspect_ratio': item.get('aspect_ratio'),
                            'category_id': cat.id if cat else None,
                            'glow': self._tile_glow(brand, cat),
                            'action': action,
                        })
                else:
                    cat_ids = sec.get('category_ids') or []
                    cats = Category.search([('id', 'in', cat_ids), ('is_published', '=', True)]) if cat_ids else Category.search([('is_published', '=', True)])
                    for idx, cat in enumerate(cats):
                        c_data = self._serialize_category(cat)
                        c_data.update({
                            'title': cat.name,
                            'bg_color': cat.color or '#F4F4F2',
                            'row_group': 1 if idx < 2 else 2,
                            'tile_size': 'large' if idx < 2 else 'small',
                            'glow': self._tile_glow(None, cat),
                        })
                        items_out.append(c_data)
                if not items_out:
                    continue

            elif sec_type == 'brand_grid':
                raw_items = sec.get('items') or []
                if raw_items:
                    for item in raw_items:
                        brand = records['brand_id'].get(item.get('brand_id'))
                        if brand and not brand.is_published:
                            continue
                        img = self._resolve_item_image(records, item, 'image_256') or (safe_image_url(brand, 'logo') if brand else None)
                        items_out.append({
                            'id': item.get('id') or (brand.id if brand else None),
                            'brand_id': brand.id if brand else None,
                            'title': item.get('title') or (brand.name if brand else None),
                            'image_url': img,
                            'bg_color': item.get('bg_color') or '#F7F7F7',
                            'action': item.get('action') if (item.get('action') or {}).get('type') not in (None, 'none') else (
                                {'type': 'brand', 'target_id': brand.id, 'title': brand.name} if brand else {'type': 'none'}
                            ),
                        })
                else:
                    brand_ids = sec.get('brand_ids') or []
                    domain = [('is_published', '=', True)]
                    if brand_ids:
                        domain.append(('id', 'in', brand_ids))
                    brands = Brand.search(domain, limit=limit)
                    for b in brands:
                        b_data = self._serialize_brand(b)
                        b_data['title'] = b.name
                        b_data['bg_color'] = '#F7F7F7'
                        items_out.append(b_data)
                if not items_out:
                    continue

            elif sec_type == 'condition_grid':
                items_out.extend(self._resolve_condition_tiles(phone_types))

            elif sec_type in ('promotional_strip', 'large_promo_banner'):
                banner_ids = sec.get('banner_ids') or []
                if banner_ids:
                    domain = Domain('id', 'in', banner_ids)
                    if not is_preview:
                        domain &= Banner._live_domain()
                    for b in Banner.search(domain):
                        items_out.append(self._serialize_banner(b))
                for item in sec.get('items', []):
                    linked_b = records['banner_id'].get(item.get('banner_id'))
                    if linked_b and not is_preview and not linked_b.is_live:
                        continue
                    img = self._resolve_item_image(records, item, 'image_1024') or (safe_image_url(linked_b, 'image_1024') if linked_b else None)
                    items_out.append({
                        'id': item.get('id'),
                        'title': item.get('title') or (linked_b.headline if linked_b else None),
                        'subtitle': item.get('subtitle') or (linked_b.subtitle if linked_b else None),
                        'badge_text': item.get('badge_text') or (linked_b.badge if linked_b else None),
                        'price_text': item.get('price_text'),
                        'cta_label': item.get('cta_label') or (linked_b.cta_label if linked_b else None),
                        'image_url': img,
                        'bg_color': item.get('bg_color') or (linked_b.bg_color if linked_b else cfg.get('bg_color')),
                        'bg_color_end': item.get('bg_color_end') or (linked_b.bg_color_end if linked_b else cfg.get('bg_color_end')),
                        'text_color': item.get('text_color') or (linked_b.text_color if linked_b else cfg.get('text_color')),
                        'action': item.get('action') if (item.get('action') or {}).get('type') not in (None, 'none') else (
                            self._banner_action(linked_b) if linked_b else sec.get('action')
                        ),
                    })
                if not items_out and (section_image or sec.get('title')):
                    items_out.append({
                        'id': sec.get('id'),
                        'title': sec.get('title'),
                        'subtitle': sec.get('subtitle'),
                        'badge_text': cfg.get('badge_text'),
                        'price_text': cfg.get('price_text'),
                        'cta_label': cfg.get('cta_label') or 'Explore',
                        'image_url': section_image,
                        'bg_color': cfg.get('bg_color'),
                        'bg_color_end': cfg.get('bg_color_end'),
                        'text_color': cfg.get('text_color'),
                        'action': sec.get('action'),
                    })
                if not items_out:
                    continue

            elif sec_type == 'featured_product':
                for item in sec.get('items', []):
                    pid = item.get('product_id')
                    tmpl = records['product_id'].get(pid)
                    if (not tmpl or not tmpl.is_published or not tmpl.sale_ok
                            or not _allows(tmpl, phone_types)):
                        continue
                    items_out.append({
                        'id': item.get('id'),
                        'badge_text': item.get('badge_text'),
                        'cta_label': item.get('cta_label') or 'Buy now',
                        'bg_color': item.get('bg_color'),
                        'text_color': item.get('text_color'),
                        'product': cards.add(tmpl, item.get('badge_text')),
                        'action': {'type': 'product', 'target_id': tmpl.id, 'title': tmpl.name},
                    })
                # A collection counts as well as a hand-picked list. Only the
                # list was read here, so a featured section pointing at a
                # collection resolved to nothing and was dropped without a word
                # -- while the builder, which treats either as content, said it
                # was fine.
                if not items_out and (sec.get('product_ids') or sec.get('collection_id')):
                    prods, _total = self._resolve_section_products(sec, 1, cards, phone_types)
                    for p in prods:
                        items_out.append({
                            'id': p['id'],
                            'badge_text': cfg.get('badge_text') or 'Featured',
                            'cta_label': cfg.get('cta_label') or 'Shop now',
                            'bg_color': cfg.get('bg_color'),
                            'text_color': cfg.get('text_color'),
                            'product': p,
                            'action': {'type': 'product', 'target_id': p['id'], 'title': p['name']},
                        })
                if not items_out:
                    continue

            elif sec_type == 'video_carousel':
                for item in sec.get('items', []):
                    tmpl = records['product_id'].get(item.get('product_id'))
                    if tmpl and (not tmpl.is_published or not tmpl.sale_ok):
                        tmpl = None
                    img = self._resolve_item_image(records, item, 'image_512') or (safe_image_url(tmpl) if tmpl else None)
                    items_out.append({
                        'id': item.get('id'),
                        'title': item.get('title') or (tmpl.name if tmpl else None),
                        'subtitle': item.get('subtitle'),
                        'image_url': img,
                        'video_url': item.get('video_url'),
                        'video_duration': item.get('video_duration'),
                        'product': cards.add(tmpl) if tmpl else None,
                        'action': item.get('action') or (
                            {'type': 'product', 'target_id': tmpl.id, 'title': tmpl.name} if tmpl else {'type': 'none'}
                        ),
                    })
                if not items_out:
                    continue

            elif sec_type == 'quality_checks':
                # The picture is the section's own, and `points` and `cta_label`
                # travel in its config: one point per item, in the same order.
                for item in sec.get('items', []):
                    items_out.append({
                        'id': item.get('id'),
                        'title': item.get('title'),
                        'subtitle': item.get('subtitle'),
                        'icon_name': item.get('icon_name'),
                    })
                if not items_out:
                    continue

            elif sec_type == 'service_links':
                # The first item is the large card and the rest are small tiles.
                # The order says which is which, so an administrator changes the
                # large one by dragging a row, not by setting something.
                for index, item in enumerate(sec.get('items', [])):
                    items_out.append({
                        'id': item.get('id'),
                        'title': item.get('title'),
                        'subtitle': item.get('subtitle'),
                        'cta_label': item.get('cta_label'),
                        'icon_name': item.get('icon_name'),
                        'image_url': self._resolve_item_image(
                            records, item, 'image_512' if index else 'image_1024'),
                        'bg_color': item.get('bg_color'),
                        'bg_color_end': item.get('bg_color_end'),
                        'text_color': item.get('text_color'),
                        'action': item.get('action') or {'type': 'none'},
                    })
                if not items_out:
                    continue

            else:
                # budget_grid, announcement_strip, trust_benefits, search_bar, spacer_divider
                for item in sec.get('items', []):
                    img = self._resolve_item_image(records, item, 'image_512')
                    items_out.append({
                        'id': item.get('id'),
                        'title': item.get('title'),
                        'subtitle': item.get('subtitle'),
                        'badge_text': item.get('badge_text'),
                        'cta_label': item.get('cta_label'),
                        'price_text': item.get('price_text'),
                        'icon_name': item.get('icon_name'),
                        'bg_color': item.get('bg_color'),
                        'text_color': item.get('text_color'),
                        'image_url': img,
                        'min_price': item.get('min_price'),
                        'max_price': item.get('max_price'),
                        'action': item.get('action') or {'type': 'none'},
                    })

            resolved_sections.append({
                'id': sec.get('id'),
                # The internal name: the studio's preview labels every section
                # with it, and without it an untitled section had a blank label.
                'name': sec.get('name'),
                'type': sec_type,
                'sequence': sec.get('sequence', 10),
                'title': sec.get('title'),
                'subtitle': sec.get('subtitle'),
                'collection_id': sec.get('collection_id'),
                'total_products': total_products,
                'image_url': section_image,
                'campaign': campaign_data,
                'action': sec.get('action') or {'type': 'none'},
                'config': cfg,
                'items': items_out,
                'products': products_out,
            })

        cards.resolve()
        return {
            'schema_version': snapshot.get('schema_version', 1),
            'layout_version': snapshot.get('version', 1),
            'layout_key': snapshot.get('layout_key', 'store_home'),
            # What this layout is scoped to, so the app can hold the same line
            # on content it already has cached from an older build.
            'phone_types': list(phone_types) if phone_types else [],
            'platform': snapshot.get('platform', 'all'),
            'min_app_version': snapshot.get('min_app_version', '1.0.0'),
            'server_time': fields.Datetime.to_string(now),
            'cache_ttl': snapshot.get('cache_ttl', 300),
            'sections': resolved_sections,
        }
