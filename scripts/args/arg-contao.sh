#!/usr/bin/env bash

argparse "$@" <<ARGEOF || exit 1
parser.add_argument('PROJECT_NAME',
                    help='The name of the project: its folder, its DDEV project and its host name.')
parser.add_argument('-i', '--install',
                    action='store_true',
                    default=False,
                    help='Set up the database with the site\'s own migrations; the workspace account is the first administrator of the back end.')
parser.add_argument('-a', '--add-users',
                    action='store_true',
                    default=False,
                    help='With --install, add the default accounts: the ones the test scenarios log in as (administrator, editor, member).')
parser.add_argument('-t', '--test-content',
                    action='store_true',
                    default=False,
                    help='With --install, add the test content of the step pack: a theme and a layout, a page tree, articles, 12 news, 4 events, a contact form, a member login and a protected page, an Editors user group and a Members member group.')
parser.add_argument('-v', '--version',
                    default="5.7",
                    choices=['5.7', '6.0'],
                    help='The release line of the Managed Edition: 5.7 (long-term support) or 6.0. Example: --version 6.0')
parser.add_argument('-l', '--launch',
                    action='store_true',
                    default=False,
                    help='Open the site in a browser when it is ready.')
parser.add_argument('--php-version',
                    default="",
                    choices=['8.4', '8.3'],
                    help='PHP version for the project container; empty means 8.4. Example: --php-version 8.3')
ARGEOF
