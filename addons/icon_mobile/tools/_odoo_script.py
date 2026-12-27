"""What the print-first scripts in this folder share: getting an Odoo environment.

They are ordinary programs rather than something piped into ``odoo-bin shell``,
because the shell takes no arguments of its own, and "print unless told
otherwise" deserves a real ``--apply`` that nobody can leave switched on in a
file.
"""
import argparse
import sys
from pathlib import Path


def main(description, run, switches=None):
    """Parse the command line and call ``run(env, apply)``; save only with ``--apply``.

    ``switches`` are a script's own on/off options, as {'--only-hero': help}. Each
    reaches ``run`` by name, ``only_hero=True``. They have to be named here:
    whatever this parser does not know is handed to Odoo, which stops at it.
    """
    sys.stdout.reconfigure(encoding='utf-8')
    parser = argparse.ArgumentParser(
        description=description,
        epilog='Anything else is handed to Odoo, for example --db_port 5432.')
    parser.add_argument('-c', '--config', required=True, help='the Odoo configuration file')
    # Asked for every time. The configuration file names the live database, and
    # falling back on it is how a trial run ends up in the wrong place.
    parser.add_argument('-d', '--database', required=True, help='the database to work on')
    parser.add_argument('--apply', action='store_true', help='save the changes; without it they are only printed')
    own = [parser.add_argument(name, action='store_true', help=text).dest
           for name, text in (switches or {}).items()]
    args, extra = parser.parse_known_args()

    # Run with Odoo's own Python, the server is the folder next to it.
    server = Path(sys.executable).resolve().parent.parent / 'server'
    if server.is_dir():
        sys.path.insert(0, str(server))
    import odoo
    from odoo.modules.registry import Registry

    odoo.tools.config.parse_config(
        ['-c', args.config, '-d', args.database, '--no-http', '--max-cron-threads=0', *extra], setup_logging=True)
    registry = Registry(args.database)
    with registry.cursor() as cr:
        if not args.apply:
            # Not only a promise: the database itself refuses a write.
            cr.execute('SET TRANSACTION READ ONLY')
        print(f'Database: {args.database}   ' + ('SAVING CHANGES' if args.apply else 'print only, nothing is saved'))
        env = odoo.api.Environment(cr, odoo.SUPERUSER_ID, {})
        run(env, args.apply, **{name: getattr(args, name) for name in own})
        if args.apply:
            env.flush_all()
            cr.commit()
            # Tells a server that is already running to drop what it has cached.
            registry.signal_changes()
            print('\nSaved.')
        else:
            cr.rollback()
            print('\nNothing was saved. Run it again with --apply to save.')
