#!/usr/bin/env bash

# Installed by the Contao plugin (plugins.sh --install contao); __WORKSPACE__ is the workspace it was installed into.
#
# The console of one Contao site of this workspace, in its container: say what the site is and who
# its accounts are, run a command of the site's console, update its packages, add or remove the
# default accounts. Nothing here runs on the host.

# Bootstrap.
# Find the workspace tooling from this script, so a fresh clone needs no setup.
WORKSPACE_SCRIPTS="${WORKSPACE_SCRIPTS:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../core/scripts" && pwd)}";
source ${WORKSPACE_SCRIPTS}/bootstrap.sh || exit 1 ;

# Load workspace settings.
eval $(parse_yaml ${WORKSPACE_CONFIG}/workspace.__WORKSPACE__.settings.yml);

# Distribution.
distribution_name="contao";

ARGPARSE_DESCRIPTION="Run the console of a Contao site of __WORKSPACE__: status, a command, updates, the default accounts"
# The args file comes with the plugin: core/scripts/plugins/contao/ is where plugins.sh --install puts it.
source ${WORKSPACE_SCRIPTS}/plugins/contao/args/arg-contao-cli.sh || exit 1 ;

shift $#;

contao_cli_tool ;
