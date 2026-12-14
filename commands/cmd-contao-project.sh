#!/usr/bin/env bash

# workspace-name: Contao (Managed Edition)

# Installed by the Contao plugin (plugins.sh --install contao); __WORKSPACE__ is the workspace it was installed into.
#
# Build a Contao site in a container from the Managed Edition, at https://<name>.ddev.site (DDEV project
# type php, docroot public; the back end at /contao). With --install its database is set up with the
# site's own migrations and the workspace account is its first administrator; with --test-content it
# gets the test content of the step pack, and with --add-users the default accounts.

# Bootstrap.
# Find the workspace tooling from this script, so a fresh clone needs no setup.
WORKSPACE_SCRIPTS="${WORKSPACE_SCRIPTS:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../core/scripts" && pwd)}";
source ${WORKSPACE_SCRIPTS}/bootstrap.sh || exit 1 ;

# Load workspace settings.
eval $(parse_yaml ${WORKSPACE_CONFIG}/workspace.__WORKSPACE__.settings.yml);

# Distribution.
distribution_name="contao";
distribution_title="Contao";
distribution_webroot="public";

ARGPARSE_DESCRIPTION="Build a ${distribution_title} site in __WORKSPACE__"
# The args file comes with the plugin: core/scripts/plugins/contao/ is where plugins.sh --install puts it.
source ${WORKSPACE_SCRIPTS}/plugins/contao/args/arg-contao.sh || exit 1 ;

shift $#;

contao_build ;
