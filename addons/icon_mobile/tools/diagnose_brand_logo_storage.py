"""Read-only Odoo shell probe for a brand logo's storage and HTTP delivery."""

brand = env['icon.device.brand'].sudo().browse(1)
attachment = env['ir.attachment'].sudo().search([
    ('res_model', '=', 'icon.device.brand'),
    ('res_id', '=', brand.id),
    ('res_field', '=', 'logo'),
], limit=1)
r2 = env['icon.storage.r2']

print('brand:', brand.name if brand.exists() else 'missing')
print('field uses attachments:', brand._fields['logo'].attachment)
print('backend:', r2.backend())
print('configured:', r2.is_configured())
print('delivery:', r2.delivery_mode())
print('attachment:', attachment.id or 'missing')
if attachment:
    print('mimetype:', attachment.mimetype)
    print('store_fname:', attachment.store_fname or 'none')
    print('database bytes:', bool(attachment.db_datas))
    if attachment.store_fname:
        print('local copy:', attachment._local_exists(attachment.store_fname))
        print('R2 object:', r2.has_object(attachment.store_fname, use_cache=False))
        print('HTTP stream type:', attachment._to_http_stream().type)
