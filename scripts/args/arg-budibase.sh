#!/usr/bin/env bash

argparse "$@" <<ARGEOF || exit 1
parser.add_argument('PROJECT_NAME',
                    help='The name of the project: its folder, its DDEV project and its host name.')
parser.add_argument('-i', '--install',
                    action='store_true',
                    default=False,
                    help='Install the site: make its first account, administrator@example.com, an Admin. Without it the site comes as it is, and the browser shows its setup page.')
parser.add_argument('-a', '--add-users',
                    action='store_true',
                    default=False,
                    help='With --install, add the other default accounts (creator, a Creator; appuser, an App user) and the workspace Webship Orders with its test app Orders, published at /app/webship-orders/orders: what the test scenarios log in as and use.')
parser.add_argument('-v', '--budibase-version',
                    default="",
                    help='The release tag of the official image budibase/budibase, v4.5.0 (the current one) by default. Example: --budibase-version v4.5.0')
parser.add_argument('-l', '--launch',
                    action='store_true',
                    default=False,
                    help='Open the site in a browser when it is ready.')
ARGEOF
