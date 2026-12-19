#!/usr/bin/env bash

argparse "$@" <<ARGEOF || exit 1
parser.add_argument('PROJECT_NAME',
                    help='The name of the project: its folder, its DDEV project and its host name.')
parser.add_argument('-i', '--install',
                    action='store_true',
                    default=False,
                    help='Install the site with its first account administrator (administrator@example.com, the Root role, the workspace\'s shared password). Without it the site installs itself with the image\'s own first account.')
parser.add_argument('-a', '--add-users',
                    action='store_true',
                    default=False,
                    help='With --install, add the default accounts manager (Admin) and member (Member), the collection Orders with five records and the page Orders of the menu: what the test scenarios log in as and use.')
parser.add_argument('-v', '--nocobase-version',
                    default="",
                    help='The release tag of the official image nocobase/nocobase, 2.2.62 (the current one) by default. Example: --nocobase-version 2.2.62')
parser.add_argument('-l', '--launch',
                    action='store_true',
                    default=False,
                    help='Open the site in a browser when it is ready.')
ARGEOF
