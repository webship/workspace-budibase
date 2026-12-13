#!/usr/bin/env bash

argparse "$@" <<ARGEOF || exit 1
parser.add_argument('PROJECT_NAME',
                    help='The Budibase project in this workspace.')
parser.add_argument('-e', '--exec',
                    default="_none_",
                    help='A command run in the site\'s container, in its app folder (/app). Example: --exec "pm2 list" or --exec "node --version"')
parser.add_argument('--restart',
                    action='store_true',
                    default=False,
                    help='Restart the project and wait for the site.')
parser.add_argument('--logs',
                    action='store_true',
                    default=False,
                    help='Show the end of the site\'s log (its services).')
parser.add_argument('--counts',
                    action='store_true',
                    default=False,
                    help='Say what the site holds (the workspaces, the users, the apps of Webship Orders and the rows of its table), through its API.')
parser.add_argument('--tidy',
                    action='store_true',
                    default=False,
                    help='Remove what a stopped test run may leave: the apps of Webship Orders named "Webship test ...".')
parser.add_argument('-a', '--add-users',
                    action='store_true',
                    default=False,
                    help='Make the default accounts (creator, appuser) through the site\'s API, and put the test workspace Webship Orders back.')
parser.add_argument('-x', '--cancel-users',
                    action='store_true',
                    default=False,
                    help='Remove the default accounts creator and appuser (the administrator stays).')
ARGEOF
