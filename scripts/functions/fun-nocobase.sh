#!/usr/bin/env bash

# NocoBase for the Webship Workspace: build a site of the low-code app builder (its Community Edition, from the official
# image), make its default accounts and its test data through its own API, run its own CLI, and wire its step pack into
# the testing setup.
#
# Placed by `plugins.sh --install nocobase` in core/scripts/plugins/nocobase/functions/, where bootstrap sources it after
# the core's own functions. Everything runs in containers (DDEV by default), never on the host: the official image
# `nocobase/nocobase` runs as a service of the project (capped at 1.5 GB), PostgreSQL from its official image as another
# (capped at 512 MB), and the project's web server passes every request on to the site. No public domain, no hosted
# service, no licence key and no commercial plugin.
#
# DDEV has no project type for NocoBase, so a site of this plugin is a generic project that the plugin claims with a
# file of its own (.ddev/config.nocobase.yaml, written by the builder: the address of the service for the web
# container, the release, whether it was installed), and four names are the ones the core's tools look for:
#   set_nocobase_users          the default accounts                              (cmd-tools-add-users.sh <project> nocobase)
#   add_nocobase_users          make them through the site's own API              (the same tool, and --add-users of the builder)
#   cancel_nocobase_users       delete them again                                 (cmd-tools-cancel-users.sh <project> nocobase)
#   testing_configure_nocobase  the step pack in the testing stack                (cmd-tools-testing.sh <project>)

# The step pack a NocoBase site is tested with, and the release line it is required at.
readonly NOCOBASE_STEPS_PACKAGE='@webship-js/nocobase-steps';
readonly NOCOBASE_STEPS_VERSION='^2.0.0';

# The release of the official image the builder makes a site at when none is asked for (the current one), where the
# project lives in the web container, the address of the site's service for the web container, and the memory caps.
readonly NOCOBASE_DEFAULT_VERSION='2.2.62';
readonly NOCOBASE_ROOT='/var/www/html';
readonly NOCOBASE_SERVICE='http://nocobase';
readonly NOCOBASE_MEMORY='1536m';
readonly NOCOBASE_DB_MEMORY='512m';

# The default accounts, the ones a scenario logs in as: each signs in with its username (or its email address).
# Accounts are configuration: administrator is the site's first account (made by the install, the Root role, with Admin
# and Member too), manager and member are made through the site's API. A test suite never creates or deletes one.
function set_nocobase_users() {
  users=(administrator manager member);
  local user ;
  for user in "${users[@]}" ; do
    printf -v "user_${user}_name" '%s' "${user}" ;
    printf -v "user_${user}_mail" '%s' "${user}@example.com" ;
    printf -v "user_${user}_password" '%s' 'dD.123123ddd' ;
  done
  user_administrator_role='Root' ;
  user_manager_role='Admin' ;
  user_member_role='Member' ;
}

# Is this folder a NocoBase site of this plugin? The builder leaves .ddev/config.nocobase.yaml in it.
function nocobase_is_project() {
  [ -f "$1/.ddev/config.nocobase.yaml" ] ;
}

# Go to the project a tool was asked about, or say why not.
function nocobase_enter_project() {
  local project_path="${WORKSPACE_ROOT}/${doc_name}/${PROJECT_NAME}";
  if [ ! -d "${project_path}" ] ; then
    echo "No project ${PROJECT_NAME} in ${WORKSPACE_ROOT}/${doc_name}." ;
    return 1 ;
  fi
  if ! nocobase_is_project "${project_path}" ; then
    echo "${doc_name}/${PROJECT_NAME} is not a NocoBase site of this plugin (it has no .ddev/config.nocobase.yaml)." ;
    return 1 ;
  fi
  cd "${project_path}" || return 1 ;
}

# Was the site of a project installed with the workspace's first account (built with --install)?
function nocobase_is_installed() {
  grep -q '^  - NOCOBASE_INSTALLED=true$' "${1:-.}/.ddev/config.nocobase.yaml" 2>/dev/null ;
}

# What the container tool is told about the site: the site and its database as services of the project from the
# official images, capped in memory, with their data in volumes of the project; the project's web server passes every
# request on to the site, with the upgrade its live connection needs. .ddev/config.nocobase.yaml is also the plugin's
# claim on the project: it tells the web container where the site answers and which release it runs.
function nocobase_write_ddev_config() {
  local project_path="$1" version="$2" base_url="$3" install="$4" ;
  local app_key root_env="" ;
  app_key="$(head -c 32 /dev/urandom | od -An -tx1 | tr -d ' \n')" ;
  if [ "${install}" == 'true' ] ; then
    set_nocobase_users ;
    # The first account's name; its password is set through the site's API by the site script, never written here.
    root_env="      - INIT_ROOT_USERNAME=${user_administrator_name}
      - INIT_ROOT_NICKNAME=${user_administrator_name}
      - INIT_ROOT_EMAIL=${user_administrator_mail}" ;
    users=() ;
  fi
  mkdir -p "${project_path}/.ddev/nginx_full" || return 1 ;
  cat > "${project_path}/.ddev/config.nocobase.yaml" <<YAMLEOF
# NocoBase in this project, and the claim of the workspace's NocoBase plugin on it. Written by the NocoBase builder of
# the workspace; build again rather than editing by hand. The site is the nocobase service, its database the
# nocobase-db service (.ddev/docker-compose.nocobase.yaml); the web container passes every request on to the site
# (.ddev/nginx_full/nginx-site.conf) and reads where it answers here.
web_environment:
  - NOCOBASE_SERVICE=${NOCOBASE_SERVICE}
  - NOCOBASE_VERSION=${version}
  - NOCOBASE_URL=${base_url}
  - NOCOBASE_INSTALLED=${install}
YAMLEOF
  cat > "${project_path}/.ddev/docker-compose.nocobase.yaml" <<YAMLEOF
## The app builder of this project (its Community Edition, ${version}) and its database, as services. The project's web
## server passes every request on to it. Its files and its database are in volumes of the project. Written by the
## NocoBase builder of the workspace; build again rather than editing by hand.
services:
  nocobase:
    container_name: ddev-\${DDEV_SITENAME}-nocobase
    image: nocobase/nocobase:${version}
    restart: "no"
    mem_limit: ${NOCOBASE_MEMORY}
    labels:
      com.ddev.site-name: \${DDEV_SITENAME}
      com.ddev.approot: \${DDEV_APPROOT}
    depends_on:
      - nocobase-db
    environment:
      - APP_KEY=${app_key}
      - APP_ENV=production
      - DB_DIALECT=postgres
      - DB_HOST=nocobase-db
      - DB_PORT=5432
      - DB_DATABASE=nocobase
      - DB_USER=nocobase
      - DB_PASSWORD=nocobase
      - DB_UNDERSCORED=false
      - TZ=UTC
      - INIT_APP_LANG=en-US
${root_env}
    expose:
      - "80"
    volumes:
      - nocobase-storage:/app/nocobase/storage
  nocobase-db:
    container_name: ddev-\${DDEV_SITENAME}-nocobase-db
    image: postgres:16
    restart: "no"
    mem_limit: ${NOCOBASE_DB_MEMORY}
    labels:
      com.ddev.site-name: \${DDEV_SITENAME}
      com.ddev.approot: \${DDEV_APPROOT}
    environment:
      - POSTGRES_USER=nocobase
      - POSTGRES_PASSWORD=nocobase
      - POSTGRES_DB=nocobase
    volumes:
      - nocobase-db:/var/lib/postgresql/data
volumes:
  nocobase-storage:
    name: ddev-\${DDEV_SITENAME}-nocobase-storage
  nocobase-db:
    name: ddev-\${DDEV_SITENAME}-nocobase-db
YAMLEOF
  # An empty line where no first account is set keeps the file valid.
  sed -i '/^$/d' "${project_path}/.ddev/docker-compose.nocobase.yaml" ;
  cat > "${project_path}/.ddev/nginx_full/nginx-site.conf" <<'NGINXEOF'
# The whole site is the app builder's container (the nocobase service); the web server only passes requests on, with
# the upgrade its live connection (a websocket) needs. Written by the NocoBase builder of the workspace.
map $http_upgrade $connection_upgrade {
    default upgrade;
    '' close;
}
server {
    listen 80 default_server;
    listen 443 ssl default_server;
    ssl_certificate /etc/ssl/certs/master.crt;
    ssl_certificate_key /etc/ssl/certs/master.key;
    client_max_body_size 150m;
    location / {
        proxy_pass http://nocobase:80;
        proxy_http_version 1.1;
        proxy_set_header Host $host;
        proxy_set_header Upgrade $http_upgrade;
        proxy_set_header Connection $connection_upgrade;
        proxy_set_header X-Forwarded-Host $host;
        proxy_set_header X-Forwarded-Proto $http_x_forwarded_proto;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_read_timeout 300s;
        proxy_buffering off;
    }
}
NGINXEOF
}

# The site's own address, as the project's claim says it.
function nocobase_base_url() {
  sed -n 's/^  - NOCOBASE_URL=//p' "${1:-.}/.ddev/config.nocobase.yaml" ;
}

# Wait until the site answers its health check and its API (its database ready and its plugins loaded), from inside the
# web container. The first start installs the site in its database and takes a minute or two.
function nocobase_wait() {
  local attempt ;
  for attempt in $(seq 1 200) ; do
    if ddev exec "curl -fsS ${NOCOBASE_SERVICE}/api/__health_check" < /dev/null 2>/dev/null | grep -q 'ok' \
      && ddev exec "curl -fsS -o /dev/null ${NOCOBASE_SERVICE}/api/app:getInfo" < /dev/null > /dev/null 2>&1 ; then
      return 0 ;
    fi
    sleep 3 ;
  done
  echo "The site did not come up; the end of its log:" ;
  ddev logs -s nocobase --tail 60 < /dev/null 2>/dev/null ;
  return 1 ;
}

# The site's own API, by the site script run in the web container through the project's address (the web container
# answers it itself): `accounts`, `cancel`, `counts`, `tidy`, `has-page` or `make-page`. The password goes on standard
# input, never on a command line.
function nocobase_site_api() {
  local command="$1" base_url password ;
  base_url="$(nocobase_base_url .)" ;
  local plugin="${WORKSPACE_SCRIPTS}/plugins/nocobase" ;
  if [ ! -f "${plugin}/nocobase-site.py" ] || [ ! -f "${plugin}/orders-page.sql" ] ; then
    echo "nocobase-site.py and orders-page.sql are not in ${plugin}: install the plugin (plugins.sh --install nocobase)." ;
    return 1 ;
  fi
  cp "${plugin}/nocobase-site.py" .ddev/ || return 1 ;
  set_nocobase_users ;
  password="user_administrator_password" ;
  printf '%s\n' "${!password}" | ddev exec "python3 ${NOCOBASE_ROOT}/.ddev/nocobase-site.py ${command} ${base_url}" ;
}

# The page "Orders" of the menu: when the menu has no such page, its menu item through the site's API (which gives the
# roles their access), then its blocks as the site's UI editor stored them (orders-page.sql), into the site's database.
function nocobase_restore_page() {
  if ! nocobase_site_api has-page > /dev/null 2>&1 ; then
    nocobase_site_api make-page || return 1 ;
    ddev exec -s nocobase-db "psql -q -v ON_ERROR_STOP=1 -U nocobase nocobase" \
      < "${WORKSPACE_SCRIPTS}/plugins/nocobase/orders-page.sql" > /dev/null || return 1 ;
    echo "Restored the page \"Orders\" of the menu." ;
  fi
}

# The release the site runs, as its API says it.
function nocobase_versions() {
  local version ;
  version="$(ddev exec "curl -fsS ${NOCOBASE_SERVICE}/api/app:getInfo" < /dev/null 2>/dev/null | python3 -c 'import json,sys; print(json.load(sys.stdin)["data"]["version"])' 2>/dev/null)" ;
  echo "NocoBase Community Edition ${version:-$(sed -n 's/^  - NOCOBASE_VERSION=//p' .ddev/config.nocobase.yaml)}" ;
}

# Build a NocoBase site from nothing: the project, the official images as its services; with --install the first
# account administrator (the Root role), with --add-users the default accounts manager and member, the collection
# Orders with its records, and the page Orders of the menu.
function nocobase_build() {
  trim_project_name ;
  local base_url="https://${PROJECT_NAME}.ddev.site" ;
  local version="${NOCOBASE_VERSION:-${NOCOBASE_DEFAULT_VERSION}}" ;
  local project_path="${WORKSPACE_ROOT}/${doc_name}/${PROJECT_NAME}" ;
  local install='false' ;

  if ! [[ "${version}" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] ; then
    echo "--nocobase-version takes a release tag of the official image such as ${NOCOBASE_DEFAULT_VERSION} (the default), not ${version}. Nothing was changed." ;
    exit 1 ;
  fi
  if [ "${ADD_USERS}" == 'yes' ] && [ "${INSTALL}" != 'yes' ] ; then
    echo "--add-users needs --install: the default accounts are made by the workspace's first account." ;
    exit 1 ;
  fi
  if [ ${#PROJECT_NAME} -gt 40 ] || ! [[ "${PROJECT_NAME}" =~ ^[a-z0-9][a-z0-9-]*$ ]] ; then
    echo "The project name ${PROJECT_NAME} must be small letters, digits and dashes (its address and its containers take it). Nothing was changed." ;
    exit 1 ;
  fi
  [ "${INSTALL}" == 'yes' ] && install='true' ;

  cd ${WORKSPACE_ROOT}/${doc_name} || exit 1 ;

  # A project of the same name goes first, with its containers and volumes.
  drop_database ;
  rm -rf "${PROJECT_NAME}" ;
  mkdir -p "${PROJECT_NAME}/public" ;
  cd "${project_path}" || exit 1 ;

  # A generic project whose web server passes every request on to the site's service: no database container of the
  # container tool's own (the site's database is a service of the project), the Node.js of the workspace rule for a
  # test suite run in the web container.
  ddev config --project-type=generic --webserver-type=nginx-fpm --docroot=public --project-name=${PROJECT_NAME} \
    --omit-containers=db --nodejs-version=$(ddev_nodejs_version) < /dev/null || exit 1 ;
  nocobase_write_ddev_config "${project_path}" "${version}" "${base_url}" "${install}" || exit 1 ;

  echo "Starting the project: the official images (nocobase/nocobase:${version}, about 0.9 GB, and postgres:16) are pulled the first time." ;
  ddev_up start -y < /dev/null || exit 1 ;
  echo "Waiting for the site: it installs itself in its database on the first start." ;
  nocobase_wait || exit 1 ;

  if [ "${INSTALL}" == 'yes' ] && [ "${ADD_USERS}" != 'yes' ] ; then
    echo "Giving the first account the workspace's shared password through the site's API." ;
    nocobase_site_api counts > /dev/null || { echo "The first account could not be signed in." ; exit 1 ; } ;
  fi
  if [ "${ADD_USERS}" == 'yes' ] ; then
    echo "Making the default accounts, the collection Orders and the page Orders through the site's API." ;
    nocobase_site_api accounts || { echo "The default accounts could not be made." ; exit 1 ; } ;
    nocobase_restore_page || { echo "The page Orders could not be made." ; exit 1 ; } ;
  fi

  echo "${doc_name} ${PROJECT_NAME} has been built: $(nocobase_versions), at ${base_url}." ;
  if [ "${INSTALL}" == 'yes' ] && [ "${ADD_USERS}" == 'yes' ] ; then
    echo "The default accounts: administrator (Root), manager (Admin), member (Member), each @example.com with the workspace's shared password; the test page: Orders." ;
  elif [ "${INSTALL}" == 'yes' ] ; then
    echo "The first account: administrator with the workspace's shared password; add the others with cmd-tools-nocobase-cli.sh ${PROJECT_NAME} --add-users." ;
  else
    echo "The site as it comes (built without --install): it has the image's own first account; see the site's documentation." ;
  fi
  users=() ;

  if [ "${LAUNCH}" == 'yes' ] ; then
    ddev launch "${base_url}" ;
  fi

  cd ${WORKSPACE_ROOT}/${doc_name};
}

# Make the default accounts through the site's own API (an account that is there already gets its roles and the shared
# password back), with the collection Orders, its records and the page Orders.
function add_nocobase_users() {
  nocobase_enter_project || return 1 ;
  if ! nocobase_is_installed ; then
    echo "${PROJECT_NAME} has not the workspace's first account (it was built without --install): build it again with --install." ;
    cd ${WORKSPACE_ROOT}/${doc_name}; return 1 ;
  fi
  local user user_name user_mail user_password user_role ;
  for user in "${users[@]}" ; do
    user_name="user_${user}_name"; user_mail="user_${user}_mail"; user_password="user_${user}_password"; user_role="user_${user}_role";
    echo " ---------------------------------------------------------------- ";
    echo "      User name: ${!user_name}";
    echo "      User mail: ${!user_mail}";
    echo "  User password: ${!user_password}";
    echo "      User role: ${!user_role}";
    echo " ================================================================= ";
  done
  local status=0 ;
  if ! ddev describe -j 2>/dev/null | grep -q '"status":"running"' ; then
    ddev start -y < /dev/null || status=1 ;
  fi
  { nocobase_wait > /dev/null && nocobase_site_api accounts && nocobase_restore_page ; } || status=1 ;
  cd ${WORKSPACE_ROOT}/${doc_name};
  return ${status} ;
}

# Delete the default accounts manager and member through the site's API; the first account stays.
function cancel_nocobase_users() {
  nocobase_enter_project || return 1 ;
  if ! nocobase_is_installed ; then
    echo "${PROJECT_NAME} has not the workspace's first account (it was built without --install)." ;
    cd ${WORKSPACE_ROOT}/${doc_name}; return 1 ;
  fi
  local user user_name ;
  for user in "${users[@]}" ; do
    [ "${user}" == 'administrator' ] && continue ;
    user_name="user_${user}_name";
    echo " ---------------------------------------------------------------- ";
    echo "      User name: ${!user_name}";
    echo " ================================================================= ";
  done
  local status=0 ;
  nocobase_site_api cancel || status=1 ;
  cd ${WORKSPACE_ROOT}/${doc_name};
  return ${status} ;
}

# What cmd-tools-nocobase-cli.sh does: the first of --nocobase-cli, --restart, --logs, --counts, --tidy, --add-users,
# --cancel-users that was asked for; with none of them, what the site is.
function nocobase_cli_tool() {
  trim_project_name ;
  nocobase_enter_project || exit 1 ;

  if ! ddev describe -j 2>/dev/null | grep -q '"status":"running"' ; then
    ddev start -y < /dev/null || exit 1 ;
  fi

  if [ ! "${NOCOBASE_CLI}" == '_none_' ] ; then
    ddev exec -s nocobase "cd /app/nocobase && yarn nocobase ${NOCOBASE_CLI}" < /dev/null ;
    exit $? ;
  fi

  if [ "${RESTART}" == 'yes' ] ; then
    ddev restart < /dev/null > /dev/null && nocobase_wait || exit 1 ;
    echo "${PROJECT_NAME} is running again: $(nocobase_versions)." ;
  elif [ "${LOGS}" == 'yes' ] ; then
    ddev logs -s nocobase --tail 200 < /dev/null ;
  elif [ "${COUNTS}" == 'yes' ] ; then
    nocobase_site_api counts ;
  elif [ "${TIDY}" == 'yes' ] ; then
    nocobase_site_api tidy ;
  elif [ "${ADD_USERS}" == 'yes' ] ; then
    set_nocobase_users ;
    add_nocobase_users ;
  elif [ "${CANCEL_USERS}" == 'yes' ] ; then
    set_nocobase_users ;
    cancel_nocobase_users ;
  else
    echo "${doc_name}/${PROJECT_NAME}: $(nocobase_versions)" ;
    echo "  the site:  $(nocobase_base_url .)" ;
    if nocobase_is_installed ; then
      echo "Accounts (each @example.com, the workspace's shared password):" ;
      echo "  administrator (Root, with Admin and Member), manager (Admin), member (Member)" ;
      echo "  (cmd-tools-nocobase-cli.sh ${PROJECT_NAME} --counts says what the site holds)" ;
    else
      echo "  the site as it comes (built without --install): the image's own first account, no default accounts" ;
    fi
  fi
  cd ${WORKSPACE_ROOT}/${doc_name};
}

# The step pack in the testing stack of an NocoBase site. The core's testing_configure calls this in the project folder
# once webship-js is scaffolded and before the dependencies are installed; for a project that is not one of this
# plugin's it changes nothing.
#
# It adds the pack to package.json, lists its step definitions in cucumber.js after webship-js's own, gives cucumber.js
# the tags that keep the pack's assertions that must fail out of a normal run, the manager account of the clean-up, the
# browser messages that are not the app's fault, and the users registry of the default accounts (a handle a scenario
# reads, mapped to an account), and writes a first feature when the project has none of its own. Every part is skipped when it is
# already there, so a second run adds what the first missed and never resets a suite.
function testing_configure_nocobase() {
  local project_path="$1";
  nocobase_is_project "${project_path}" || return 0 ;
  if [ ! -f "${project_path}/cucumber.js" ] || [ ! -f "${project_path}/package.json" ] ; then
    echo "  NocoBase: cucumber.js is not here yet — run the testing setup again once webship-js is scaffolded." ;
    return 1 ;
  fi

  echo "Adding the NocoBase step pack (${NOCOBASE_STEPS_PACKAGE} ${NOCOBASE_STEPS_VERSION}).";
  set_nocobase_users ;
  local registry="" user user_mail user_password ;
  for user in "${users[@]}" ; do
    user_mail="user_${user}_mail"; user_password="user_${user}_password";
    registry="${registry}${user}|${!user_mail}|${!user_password}"$'\n' ;
  done

  local site_name ;
  site_name="$(sed -n 's/^name:[[:space:]]*"\{0,1\}\([A-Za-z0-9._-]*\)"\{0,1\}[[:space:]]*$/\1/p' "${project_path}/.ddev/config.yaml" | head -n 1)" ;

  python3 - "${project_path}" "${NOCOBASE_STEPS_PACKAGE}" "${NOCOBASE_STEPS_VERSION}" 'CMS' "${registry}" "https://${site_name:-${PROJECT_NAME}}.ddev.site" <<'PYEOF' || return 1
import json, re, sys

project, pack, version, prefix, registry, address = sys.argv[1:7]

# package.json: the pack as a dev dependency, at the release line this plugin was proven on.
pkg_file = project + '/package.json'
pkg = json.load(open(pkg_file))
if pack not in pkg.get('dependencies', {}) and pack not in pkg.get('devDependencies', {}):
    pkg.setdefault('devDependencies', {})[pack] = version
    open(pkg_file, 'w').write(json.dumps(pkg, indent=4) + '\n')
    print('  package.json: %s %s' % (pack, version))

cucumber_file = project + '/cucumber.js'
src = open(cucumber_file).read()
before = src

if ('node_modules/%s/' % pack) not in src:
    line = "'node_modules/%s/tests/step-definitions/**/*.js'," % pack
    core = re.search(r"^([ \t]*)'node_modules/webship-js/tests/step-definitions/[^']*',.*$", src, re.M)
    opening = re.search(r"^([ \t]*)require:[ \t]*\[[ \t]*$", src, re.M)
    if core:
        src = src[:core.end()] + '\n' + core.group(1) + line + src[core.end():]
    elif opening:
        src = src[:opening.end()] + '\n' + opening.group(1) + '  ' + line + src[opening.end():]
    else:
        sys.exit("  cucumber.js has no require list this can add to. Add this line to it:\n    " + line)
    print('  cucumber.js: the step definitions of %s' % pack)

if not re.search(r"^[ \t]*tags:", src, re.M):
    default = re.search(r"^([ \t]*)default:[ \t]*\{[ \t]*$", src, re.M)
    if default:
        pad = default.group(1) + '  '
        block = [
            pad + "// The pack's assertions that must fail are no part of a normal run.",
            pad + "tags: process.env.CUCUMBER_TAGS || 'not @wip and not @must-fail',",
        ]
        src = src[:default.end()] + '\n' + '\n'.join(block) + src[default.end():]
        print('  cucumber.js: the tags that keep the assertions that must fail out of a normal run')

world = re.search(r"^([ \t]*)worldParameters:[ \t]*\{[ \t]*$", src, re.M)
if not world:
    sys.exit("  cucumber.js has no worldParameters block to add the users registry to.")
pad = world.group(1) + '  '
additions = []
if not re.search(r"^[ \t]*manager:", src, re.M):
    additions += [
        pad + "// The account that removes what a scenario made (records, collections and menu pages named \"Webship test ...\"), through the site's API.",
        pad + "manager: process.env.MANAGER || 'administrator',",
    ]
    print('  cucumber.js: the manager account of the clean-up')
if not re.search(r"^[ \t]*javascript:", src, re.M):
    additions += [
        pad + "// Not the app's fault, so left out: a visitor's page asks the site who is signed in and gets 401, and a refused sign-in",
        pad + "// or password change answers 401 or 400 the same way (each logged as a failed resource and an AxiosError), and a form",
        pad + "// refused in the browser (an empty required field) logs \"Form submission error\" and its errors (an array).",
        pad + "javascript: { mode: process.env.WEBSHIP_JS_ERROR_MODE || 'warn', levels: ['error'], ignore: 'status of 40[01]|Request failed with status code 40[01]|Form submission error|^Array\\\\(\\\\d+\\\\)$', beforeScenario: false, afterScenario: true },",
    ]
if not re.search(r"^[ \t]*users:[ \t]*\{", src, re.M):
    rows = [r.split('|') for r in registry.splitlines() if r.strip()]
    additions += [
        pad + "// The users registry: a handle a scenario reads, mapped to an account of the site (the default accounts:",
        pad + "// cmd-tools-nocobase-cli.sh --add-users). Override one with %s_<HANDLE>_USERNAME, _EMAIL and _PASSWORD." % prefix,
        pad + "users: {",
    ]
    for handle, mail, password in rows:
        env = '%s_%s' % (prefix, handle.upper())
        additions.append(pad + "  %s: { username: process.env.%s_USERNAME || '%s', email: process.env.%s_EMAIL || '%s', password: process.env.%s_PASSWORD || '%s' }," % (handle, env, handle, env, mail, env, password))
    additions.append(pad + "},")
    print('  cucumber.js: the users registry (%s)' % ', '.join(r[0] for r in rows))
if additions:
    src = src[:world.end()] + '\n' + '\n'.join(additions) + src[world.end():]

# The address the suite opens when LAUNCH_URL is not set: the placeholder of the scaffold becomes the site's.
placeholder = "process.env.LAUNCH_URL || 'http://localhost:8080'"
if placeholder in src:
    src = src.replace(placeholder, "process.env.LAUNCH_URL || '%s'" % address)
    print('  cucumber.js: the address of the site (%s)' % address)

if src != before:
    open(cucumber_file, 'w').write(src)
PYEOF

  # A first feature, when the project has none for the site yet.
  local feature="${WORKSPACE_SCRIPTS}/plugins/nocobase/site.feature" ;
  if [ -f "${feature}" ] && [ ! -f "${project_path}/tests/features/site.feature" ] ; then
    mkdir -p "${project_path}/tests/features" && cp "${feature}" "${project_path}/tests/features/site.feature" \
      && echo "  tests/features/site.feature: a first feature for the sign-in, the accounts and the test page" ;
  fi

  # The scenarios log in as the default accounts and use the test page: make sure a site with its first account has
  # them, once it answers again (installing the webship-js add-on restarts the project, and the site with it).
  if nocobase_is_installed "${project_path}" ; then
    if ( cd "${project_path}" && nocobase_wait > /dev/null 2>&1 && nocobase_site_api accounts > /dev/null 2>&1 && nocobase_restore_page > /dev/null 2>&1 ) ; then
      echo "  the default accounts are in the site (${users[*]}), with the collection Orders and the page Orders" ;
    else
      echo "  The default accounts could not be made: is the site running (ddev start in ${project_path})?" ;
    fi
  else
    echo "  ${PROJECT_NAME:-the site} has no first account (built without --install): the scenarios of tests/features/site.feature do not apply." ;
  fi
}
