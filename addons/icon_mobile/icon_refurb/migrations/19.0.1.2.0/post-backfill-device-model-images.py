"""Put the store's own phone photos on the device models they are linked to.

Device models come out of the GSMArena catalogue import with a generic
silhouette render, which is what the Device Models list was showing instead of
the uploaded photos. ``_sync_device_model_image`` replaces that render on every
later save; this applies it to the products already in the database.

Images are attachment-backed (``image.mixin`` uses ``fields.Image``, so neither
table has an ``image_1920`` column), which is why the candidates are found by
joining ``ir_attachment`` rather than reading a column.
"""


def migrate(cr, version):
    cr.execute("""
        SELECT DISTINCT t.device_model_id
          FROM product_template t
          JOIN icon_device_model m ON m.id = t.device_model_id
         WHERE EXISTS (
                 SELECT 1 FROM ir_attachment a
                  WHERE a.res_model = 'product.template'
                    AND a.res_field = 'image_1920'
                    AND a.res_id = t.id)
    """)
    model_ids = [row[0] for row in cr.fetchall()]
    if not model_ids:
        return

    from odoo import api, SUPERUSER_ID
    env = api.Environment(cr, SUPERUSER_ID, {})
    products = env['product.template'].search([('device_model_id', 'in', model_ids)])
    products._sync_device_model_image()
