-- a copy of the shop does not e-mail the administrator
DELETE FROM ir_config_parameter WHERE key = 'icon_admin.brevo_api_key';
