r"""Run an attachment storage migration from the command line, to the end.

The admin page drives the same job through a cron, one batch a minute. This is the
same thing without the waiting: use it for the real cutover, when you want the whole
filestore moved while you watch, and for servers whose cron is switched off.

    docker compose exec -T odoo odoo shell -c /etc/odoo/odoo.conf -d icon_native_dev \
        --no-http < addons/icon_mobile/tools/run_storage_migrate.py

Native Windows:

    & "C:\Program Files\Odoo 19.0.20261203\python\python.exe" `
        "C:\Program Files\Odoo 19.0.20261203\server\odoo-bin" shell `
        -c .local-native\odoo.conf -d icon_native_dev --no-http `
        < addons\icon_mobile\tools\run_storage_migrate.py

Set DIRECTION to 'to_filestore' to bring everything back out of the bucket. Set
DRY_RUN to verify every object without writing anything. Nothing is deleted either
way: the source copy stays where it is.
"""
DIRECTION = 'to_r2'      # 'to_r2' or 'to_filestore'
BATCH_SIZE = 500
DRY_RUN = False
VERIFY = True

r2 = env['icon.storage.r2']
if not r2.is_configured():
    raise SystemExit('Cloudflare R2 is not configured. Set the bucket and keys first.')

ok, message = r2.probe()
print('R2 check:', message)
if not ok:
    raise SystemExit(1)

job = env['icon.storage.migration'].create({
    'direction': DIRECTION,
    'batch_size': BATCH_SIZE,
    'dry_run': DRY_RUN,
    'verify': VERIFY,
})
job.action_start()
print('%s: %s object(s) to consider' % (job.name, job.total_keys))

# One batch per transaction, committed as it goes, so an interrupted run is simply
# resumed by running this script again -- exactly how the cron behaves.
while job.state == 'running':
    job._process_batch()
    env.cr.commit()
    print('  %5.1f%%  moved %s  already there %s  failed %s'
          % (job.progress, job.done_keys, job.skipped_keys, job.failed_keys))

print('\nFinished: %s' % job.state)
print('  moved         %s' % job.done_keys)
print('  already there %s' % job.skipped_keys)
print('  failed        %s' % job.failed_keys)
print('  bytes         %.1f MB' % (job.total_bytes / 1048576.0))

if job.failed_keys:
    print('\nFailures (fix these before switching the backend):')
    for line in job.line_ids[:20]:
        print('  %s  %s' % (line.key, line.error))
    if len(job.line_ids) > 20:
        print('  ... and %s more, see the job in Settings > Attachment Storage'
              % (len(job.line_ids) - 20))
    raise SystemExit(1)

print('\nNothing failed. Switch the backend on the storage settings page, or run:')
print("  env['ir.config_parameter'].sudo().set_param('ir_attachment.location', %r)"
      % ('r2' if DIRECTION == 'to_r2' else 'file'))
env.cr.commit()
