#!/usr/bin/env bash

argparse "$@" <<ARGEOF || exit 1
parser.add_argument('PROJECT_NAME',
                    help='The NocoBase project in this workspace.')
parser.add_argument('-c', '--nocobase-cli',
                    default="_none_",
                    help='A command of the site\'s own CLI (yarn nocobase) and its options, run in the site\'s container. A value that starts with a dash is joined to the flag with =. Example: --nocobase-cli "pm list" or --nocobase-cli="--help"')
parser.add_argument('--restart',
                    action='store_true',
                    default=False,
                    help='Restart the project and wait for the site.')
parser.add_argument('--logs',
                    action='store_true',
                    default=False,
                    help='Show the end of the site\'s log.')
parser.add_argument('--counts',
                    action='store_true',
                    default=False,
                    help='Say what the site holds (the users with their roles, the roles, the collections with their fields, the records of Orders, the menu), through its API.')
parser.add_argument('--tidy',
                    action='store_true',
                    default=False,
                    help='Remove what a stopped test run may leave: the records, the collections and the menu pages named "Webship test ...".')
parser.add_argument('-a', '--add-users',
                    action='store_true',
                    default=False,
                    help='Make the default accounts (manager with the Admin role, member with the Member role) through the site\'s API, and put the collection Orders, its records and the page Orders back.')
parser.add_argument('-x', '--cancel-users',
                    action='store_true',
                    default=False,
                    help='Delete the default accounts manager and member through the site\'s API (the administrator stays).')
ARGEOF
