#!/usr/bin/env bash

# workspace-name: Budibase (the free self-hosted release, with its test app)

# Installed by the Budibase plugin (plugins.sh --install budibase); __WORKSPACE__ is the workspace it was installed into.
#
# Build a site of the low-code platform Budibase in a container: its free self-hosted release from the official single
# image, at the current release, as a service of the project at https://<name>.ddev.site, capped at 3 GB, with its data
# in a volume of the project. With --install the site gets its first account (an Admin); with --add-users also the
# other default accounts (creator, appuser) in their roles, and the workspace Webship Orders with its test app Orders,
# published.

# Bootstrap.
# Find the workspace tooling from this script, so a fresh clone needs no setup.
WORKSPACE_SCRIPTS="${WORKSPACE_SCRIPTS:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../core/scripts" && pwd)}";
source ${WORKSPACE_SCRIPTS}/bootstrap.sh || exit 1 ;

# Load workspace settings.
eval $(parse_yaml ${WORKSPACE_CONFIG}/workspace.__WORKSPACE__.settings.yml);

# Distribution.
distribution_name="budibase";
distribution_title="Budibase";
distribution_webroot="public";

ARGPARSE_DESCRIPTION="Build a ${distribution_title} project in __WORKSPACE__"
# The args file comes with the plugin: core/scripts/plugins/budibase/ is where plugins.sh --install puts it.
source ${WORKSPACE_SCRIPTS}/plugins/budibase/args/arg-budibase.sh || exit 1 ;

shift $#;

budibase_build ;
