#!/usr/bin/env bash

# workspace-name: NocoBase (the Community Edition, with its test page)

# Installed by the NocoBase plugin (plugins.sh --install nocobase); __WORKSPACE__ is the workspace it was installed into.
#
# Build a site of the low-code app builder NocoBase in containers: its Community Edition from the official image, at
# the current release, with PostgreSQL from its official image, as services of the project at https://<name>.ddev.site
# (the site capped at 1.5 GB, its database at 512 MB). With --install the site's first account is administrator (the
# Root role); with --add-users also the default accounts manager (Admin) and member (Member), the collection Orders
# with five records, and the page Orders of the menu (a table with its add, view, edit and delete popups).

# Bootstrap.
# Find the workspace tooling from this script, so a fresh clone needs no setup.
WORKSPACE_SCRIPTS="${WORKSPACE_SCRIPTS:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../core/scripts" && pwd)}";
source ${WORKSPACE_SCRIPTS}/bootstrap.sh || exit 1 ;

# Load workspace settings.
eval $(parse_yaml ${WORKSPACE_CONFIG}/workspace.__WORKSPACE__.settings.yml);

# Distribution.
distribution_name="nocobase";
distribution_title="NocoBase";
distribution_webroot="public";

ARGPARSE_DESCRIPTION="Build a ${distribution_title} project in __WORKSPACE__"
# The args file comes with the plugin: core/scripts/plugins/nocobase/ is where plugins.sh --install puts it.
source ${WORKSPACE_SCRIPTS}/plugins/nocobase/args/arg-nocobase.sh || exit 1 ;

shift $#;

nocobase_build ;
