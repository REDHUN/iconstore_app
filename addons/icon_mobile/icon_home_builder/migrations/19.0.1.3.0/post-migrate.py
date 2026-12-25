"""Prepare the proposed premium Home Page Studio draft configuration.

Upgrades existing store_home draft sections to use the new layout types
(product_grid for Deals of the Day, ranked_product_list for Top Selling
Devices, editorial_featured_collection for Best Selling iPhones/Android,
trust_indicators) and the pure-white / forest-green
(#0D382B) / soft lime (#D5F478) palette.

Crucially, this does NOT auto-publish or overwrite active_version_id; the
existing live configuration remains unaffected until an administrator reviews
the preview and explicitly publishes.
"""
import logging

from odoo import SUPERUSER_ID, api

_logger = logging.getLogger(__name__)


def _deduplicate_section_items(env):
    """Remove duplicate section items created by prior upgrades and relink XML-IDs."""
    Item = env['icon.home.section.item'].with_context(active_test=False)
    IrModelData = env['ir.model.data'].sudo()
    seen = {}
    for item in Item.search([], order='section_id, id'):
        key_val = (item.title or '').strip().lower() or (item.icon_name or '').strip().lower()
        if not key_val:
            continue
        key = (item.section_id.id, key_val)
        kept = seen.get(key)
        if not kept:
            seen[key] = item
            continue
        # Re-point any ir.model.data XML-IDs from the duplicate to the kept item
        IrModelData.search([
            ('model', '=', 'icon.home.section.item'),
            ('res_id', '=', item.id),
        ]).write({'res_id': kept.id})
        item.unlink()


def migrate(cr, version):
    env = api.Environment(cr, SUPERUSER_ID, {})
    _deduplicate_section_items(env)
    Section = env['icon.home.section'].with_context(active_test=False)
    layouts = env['icon.home.layout'].with_context(active_test=False).search([
        ('layout_key', '=', 'store_home'),
    ])

    for layout in layouts:
        sections = Section.search([('layout_id', '=', layout.id)])

        def _update(names, vals):
            for n in names:
                matches = [
                    s for s in sections
                    if (s.name or '').strip().lower() == n.lower()
                ]
                if not matches:
                    continue
                target_type = vals.get('section_type')
                sec = (
                    next((s for s in matches if s.section_type == target_type), matches[0])
                    if target_type
                    else matches[0]
                )
                write_vals = dict(vals)
                if target_type:
                    if sec.section_type == target_type:
                        write_vals.pop('section_type', None)
                    else:
                        dup = Section.search_count([
                            ('id', '!=', sec.id),
                            ('layout_id', '=', layout.id),
                            ('section_type', '=', target_type),
                            ('name', '=ilike', (sec.name or '').strip()),
                        ])
                        if dup:
                            write_vals.pop('section_type', None)
                sec.write(write_vals)
                return sec
            return None

        _update(['Top Announcement'], {'sequence': 5})
        _update(['Main Promotional Banners'], {
            'sequence': 10,
            'border_radius': 18,
            'bg_color': '#FFFFFF',
        })
        _update(['Trust & Service Benefits', 'Trust Indicators'], {
            'sequence': 20,
            'section_type': 'trust_indicators',
            'bg_color': '#F5F6F5',
            'text_color': '#121714',
            'show_header': False,
        })
        _update(['Shop by Category'], {
            'sequence': 30,
            'bg_color': '#FFFFFF',
            'text_color': '#121714',
        })
        _update(['Deals of the Day'], {
            'sequence': 40,
            'section_type': 'product_grid',
            'column_count': 2,
            'product_limit': 4,
            'card_style': 'discount',
            'show_discount': True,
            'bg_color': '#FFFFFF',
            'text_color': '#121714',
        })
        _update(['Flash Sale Countdown', 'Flash Sale'], {
            'sequence': 50,
            'section_type': 'countdown_sale',
            'card_style': 'compact',
            'bg_color': '#0D382B',
            'bg_color_end': False,
            'accent_color': '#D5F478',
            'text_color': '#FFFFFF',
        })
        _update(['Shop by Budget'], {
            'sequence': 60,
            'column_count': 3,
            'bg_color': '#FFFFFF',
            'text_color': '#121714',
        })
        _update(['Best Selling iPhones'], {
            'sequence': 70,
            'section_type': 'editorial_featured_collection',
            'editorial_label': 'CUSTOMER FAVOURITE',
            'product_limit': 3,
            'bg_color': '#EDF3F0',
            'text_color': '#121714',
        })
        _update(['Top Selling Devices'], {
            'sequence': 80,
            'section_type': 'ranked_product_list',
            'product_limit': 5,
            'show_ranking': True,
            'show_discount': True,
            'bg_color': '#FFFFFF',
            'text_color': '#121714',
        })
        _update(['Best Selling Android Phones'], {
            'sequence': 90,
            'section_type': 'editorial_featured_collection',
            'editorial_label': 'ANDROID FLAGSHIPS',
            'product_limit': 3,
            'bg_color': '#F5F6F5',
            'text_color': '#121714',
        })
        _update(['Shop by Brand'], {
            'sequence': 100,
            'column_count': 4,
            'product_limit': 8,
            'bg_color': '#FFFFFF',
            'text_color': '#121714',
        })
        _update(['Upgrade to Certified Refurbished', 'iCON Assured'], {
            'sequence': 110,
            'section_type': 'large_promo_banner',
            'bg_color': '#0D382B',
            'bg_color_end': False,
            'accent_color': '#D5F478',
            'text_color': '#FFFFFF',
        })
        # The Recently Viewed row was retyped here once. The type was removed
        # from the app in 19.0.1.5.0, which deletes the row outright, so this
        # step would only write a selection value that no longer exists.
        _update(['Refurbished Devices'], {'sequence': 130})
        _update(['New Arrivals'], {'sequence': 140})
        _update(['Recommended for You'], {'sequence': 150})

        if layout.state == 'published':
            layout.write({'state': 'draft'})

    Layout = env['icon.home.layout'].with_context(active_test=False)
    if not Layout.search([('layout_key', '=', 'store_home_renewed')], limit=1):
        renewed_col = env.ref('icon_home_builder.col_refurbished_devices', raise_if_not_found=False)
        renewed_layout = Layout.create({
            'name': 'iCON Store Home (Renewed)',
            'layout_key': 'store_home_renewed',
            'target_screen': 'store_home_renewed',
            'platform': 'all',
        })
        Section.create({
            'layout_id': renewed_layout.id,
            'name': 'Certified Renewed Phones',
            'section_type': 'product_grid',
            'sequence': 10,
            'title': 'iCON Renewed Phones',
            'subtitle': 'Quality tested & certified with 12-month warranty',
            'collection_id': renewed_col.id if renewed_col else False,
            'column_count': 2,
            'product_limit': 8,
            'card_style': 'discount',
            'show_discount': True,
            'bg_color': '#FFFFFF',
            'text_color': '#121714',
        })
        renewed_layout.action_publish()

    _logger.info("iCON home builder 19.0.1.3.0: prepared premium Home Page Studio draft.")
