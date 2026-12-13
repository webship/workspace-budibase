#!/usr/bin/env bash

# Budibase for the Webship Workspace: build a site of the low-code platform (its free, open-source self-hosted
# release, from the official image), make its default accounts and its test app through its own API, run commands in
# its container, and wire its step pack into the testing setup.
#
# Placed by `plugins.sh --install budibase` in core/scripts/plugins/budibase/functions/, where bootstrap sources it after
# the core's own functions. Everything runs in containers (DDEV by default), never on the host: the official single
# image `budibase/budibase` runs as a service of the project (its builder, apps and worker services with the document
# database, cache and object store it bundles, capped at 3 GB), its data in a volume of the project, and the
# project's web server passes every request on to it. No public domain, no hosted service, no account anywhere, no
# licence key.
#
# DDEV has no project type for Budibase, so a site of this plugin is a generic project that the plugin claims with a
# file of its own (.ddev/config.budibase.yaml, written by the builder: the address of the service for the web
# container, the release, whether it was installed), and four names are the ones the core's tools look for:
#   set_budibase_users          the default accounts                              (cmd-tools-add-users.sh <project> budibase)
#   add_budibase_users          make them through the site's own API              (the same tool, and --add-users of the builder)
#   cancel_budibase_users       remove them again                                 (cmd-tools-cancel-users.sh <project> budibase)
#   testing_configure_budibase  the step pack in the testing stack                (cmd-tools-testing.sh <project>)

# The step pack a Budibase site is tested with, and the release line it is required at.
readonly BUDIBASE_STEPS_PACKAGE='@webship-js/budibase-steps';
readonly BUDIBASE_STEPS_VERSION='^2.0.0';

# The release of the official image the builder makes a site at when none is asked for (the current one), where the
# project lives in the web container, the address of the site's service for the web container, and the memory cap of
# that service.
readonly BUDIBASE_DEFAULT_VERSION='v4.5.0';
readonly BUDIBASE_ROOT='/var/www/html';
readonly BUDIBASE_SERVICE='http://budibase';
readonly BUDIBASE_MEMORY='3g';

# The default accounts, the ones a scenario logs in as: each signs in with its email address. Accounts are
# configuration: administrator is the site's first account (an Admin); creator is a Creator, given the test app;
# appuser is an App user, a Basic user of the test app. A test suite never creates or deletes one.
function set_budibase_users() {
  users=(administrator creator appuser);
  local user ;
  for user in "${users[@]}" ; do
    printf -v "user_${user}_name" '%s' "${user}" ;
    printf -v "user_${user}_mail" '%s' "${user}@example.com" ;
    printf -v "user_${user}_password" '%s' 'dD.123123ddd' ;
  done
  user_administrator_role='Admin' ;
  user_creator_role='Creator' ;
  user_appuser_role='App user' ;
}

# Is this folder a Budibase site of this plugin? The builder leaves .ddev/config.budibase.yaml in it.
function budibase_is_project() {
  [ -f "$1/.ddev/config.budibase.yaml" ] ;
}

# Go to the project a tool was asked about, or say why not.
function budibase_enter_project() {
  local project_path="${WORKSPACE_ROOT}/${doc_name}/${PROJECT_NAME}";
  if [ ! -d "${project_path}" ] ; then
    echo "No project ${PROJECT_NAME} in ${WORKSPACE_ROOT}/${doc_name}." ;
    return 1 ;
  fi
  if ! budibase_is_project "${project_path}" ; then
    echo "${doc_name}/${PROJECT_NAME} is not a Budibase site of this plugin (it has no .ddev/config.budibase.yaml)." ;
    return 1 ;
  fi
  cd "${project_path}" || return 1 ;
}

# Was the site of a project installed (built with --install: its first account made)?
function budibase_is_installed() {
  grep -q '^  - BUDIBASE_INSTALLED=true$' "${1:-.}/.ddev/config.budibase.yaml" 2>/dev/null ;
}

# What the container tool is told about the site. The site runs as a service of the project from the official single
# image, capped in memory, its data in a volume of the project; the project's web server passes every request on to
# it, with the upgrade its live connections need. Its keys are made once per build and kept in the project
# (.ddev/budibase.env, readable by its owner only). .ddev/config.budibase.yaml is also the plugin's claim on the
# project: it tells the web container where the service answers and which release it runs.
function budibase_write_ddev_config() {
  local project_path="$1" version="$2" base_url="$3" install="$4" ;
  mkdir -p "${project_path}/.ddev/nginx_full" || return 1 ;
  cat > "${project_path}/.ddev/config.budibase.yaml" <<YAMLEOF
# Budibase in this project, and the claim of the workspace's Budibase plugin on it. Written by the Budibase builder of
# the workspace; build again rather than editing by hand. The site is the budibase service
# (.ddev/docker-compose.budibase.yaml); the web container passes every request on to it
# (.ddev/nginx_full/nginx-site.conf) and reads where it answers here.
web_environment:
  - BUDIBASE_SERVICE=${BUDIBASE_SERVICE}
  - BUDIBASE_VERSION=${version}
  - BUDIBASE_URL=${base_url}
  - BUDIBASE_INSTALLED=${install}
YAMLEOF
  ( umask 077 ; cat > "${project_path}/.ddev/budibase.env" <<ENVEOF
JWT_SECRET=$(openssl rand -hex 32)
INTERNAL_API_KEY=$(openssl rand -hex 32)
API_ENCRYPTION_KEY=$(openssl rand -hex 32)
MINIO_ACCESS_KEY=$(openssl rand -hex 16)
MINIO_SECRET_KEY=$(openssl rand -hex 32)
COUCHDB_USER=budibase
COUCHDB_PASSWORD=$(openssl rand -hex 24)
REDIS_PASSWORD=$(openssl rand -hex 24)
LITELLM_MASTER_KEY=sk-$(openssl rand -hex 24)
LITELLM_SALT_KEY=sk-$(openssl rand -hex 24)
LITELLM_DB_PASSWORD=$(openssl rand -hex 24)
ENVEOF
  ) || return 1 ;
  cat > "${project_path}/.ddev/docker-compose.budibase.yaml" <<YAMLEOF
## The low-code platform of this project (its self-hosted release ${version}, the official single image), as a
## service. The project's web server passes every request on to it. It keeps its data in the volume of the project
## below, removed with the project. Written by the Budibase builder of the workspace; build again rather than editing
## by hand.
services:
  budibase:
    container_name: ddev-\${DDEV_SITENAME}-budibase
    image: budibase/budibase:${version}
    restart: "no"
    mem_limit: ${BUDIBASE_MEMORY}
    labels:
      com.ddev.site-name: \${DDEV_SITENAME}
      com.ddev.approot: \${DDEV_APPROOT}
    env_file:
      - budibase.env
    environment:
      - BUDIBASE_ACK_EPHEMERAL_DATA=1
      # The AI gateway the image bundles is left off (it is not needed by what the tests do, and its first start
      # loops on a migration error in this release, taking the memory of the service): the image skips it when its
      # own database is not ready at once.
      - LITELLM_DB_READY_TIMEOUT_SECONDS=0
      # A test site signs in many times from one address (the project's web server): the limit of sign-ins per
      # address (10 in 15 minutes by default) is raised; the lockout of an account after failed sign-ins stays.
      - LOGIN_IP_LOCKOUT_LIMIT=100000
      - DISABLE_ACCOUNT_PORTAL=1
      - SELF_HOSTED=1
      - ENABLE_ANALYTICS=false
      - PLATFORM_URL=${base_url}
    volumes:
      - budibase-data:/data
    expose:
      - "80"
volumes:
  budibase-data:
YAMLEOF
  cat > "${project_path}/.ddev/nginx_full/nginx-site.conf" <<'NGINXEOF'
# The whole site is the platform's container (the budibase service); the web server only passes requests on, with the
# upgrade its live connections (websockets) need. Written by the Budibase builder of the workspace.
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
    # The container tool's own health check of the web server (/phpstatus, /ping).
    include /etc/nginx/monitoring.conf;
    location / {
        proxy_pass http://budibase:80;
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
function budibase_base_url() {
  sed -n 's/^  - BUDIBASE_URL=//p' "${1:-.}/.ddev/config.budibase.yaml" ;
}

# Wait until the site answers (its databases and services up on the first start), from inside the web container.
function budibase_wait() {
  local attempt ;
  for attempt in $(seq 1 200) ; do
    if ddev exec "curl -fsS -o /dev/null ${BUDIBASE_SERVICE}/api/system/environment && curl -fsS -o /dev/null ${BUDIBASE_SERVICE}/builder/" < /dev/null > /dev/null 2>&1 ; then
      return 0 ;
    fi
    sleep 3 ;
  done
  echo "The site did not come up; the end of its log:" ;
  ddev logs -s budibase --tail 60 < /dev/null 2>/dev/null ;
  return 1 ;
}

# The site's own API, by the site script run in the web container through the project's address (the web container
# answers it itself): `setup`, `accounts`, `cancel`, `counts` or `tidy`. The password goes on standard input, never on
# a command line.
function budibase_site_api() {
  local command="$1" base_url password ;
  base_url="$(budibase_base_url .)" ;
  local plugin="${WORKSPACE_SCRIPTS}/plugins/budibase" ;
  if [ ! -f "${plugin}/budibase-site.py" ] ; then
    echo "budibase-site.py is not in ${plugin}: install the plugin (plugins.sh --install budibase)." ;
    return 1 ;
  fi
  cp "${plugin}/budibase-site.py" .ddev/ || return 1 ;
  set_budibase_users ;
  password="user_administrator_password" ;
  printf '%s\n' "${!password}" | ddev exec "python3 ${BUDIBASE_ROOT}/.ddev/budibase-site.py ${command} ${base_url}" ;
}

# The release the site runs, as its own API says it.
function budibase_versions() {
  local version ;
  version="$(ddev exec "curl -fsS ${BUDIBASE_SERVICE}/api/system/environment" < /dev/null 2>/dev/null | python3 -c 'import json,sys; print(json.load(sys.stdin).get("version",""))' 2>/dev/null)" ;
  echo "Budibase ${version:-$(sed -n 's/^  - BUDIBASE_VERSION=//p' .ddev/config.budibase.yaml)} (self-hosted)" ;
}

# Build a Budibase site from nothing: the project, the official image as its service; with --install the first account
# (an Admin), with --add-users the other default accounts in their roles and the workspace "Webship Orders" (its
# table, screens and app), published, with the accounts' access to it.
function budibase_build() {
  trim_project_name ;
  local base_url="https://${PROJECT_NAME}.ddev.site" ;
  local version="${BUDIBASE_VERSION:-${BUDIBASE_DEFAULT_VERSION}}" ;
  local project_path="${WORKSPACE_ROOT}/${doc_name}/${PROJECT_NAME}" ;
  local install='false' ;

  if ! [[ "${version}" =~ ^v[0-9]+\.[0-9]+\.[0-9]+(-[a-z]+)?$ ]] ; then
    echo "--budibase-version takes a release tag of the official image such as ${BUDIBASE_DEFAULT_VERSION} (the default), not ${version}. Nothing was changed." ;
    exit 1 ;
  fi
  if [ "${ADD_USERS}" == 'yes' ] && [ "${INSTALL}" != 'yes' ] ; then
    echo "--add-users needs --install: the default accounts are made once the site has its first account." ;
    exit 1 ;
  fi
  if [ ${#PROJECT_NAME} -gt 40 ] || ! [[ "${PROJECT_NAME}" =~ ^[a-z0-9][a-z0-9-]*$ ]] ; then
    echo "The project name ${PROJECT_NAME} must be small letters, digits and dashes (its address and its container take it). Nothing was changed." ;
    exit 1 ;
  fi
  [ "${INSTALL}" == 'yes' ] && install='true' ;

  cd ${WORKSPACE_ROOT}/${doc_name} || exit 1 ;

  # A project of the same name goes first, with its containers and volumes.
  drop_database ;
  rm -rf "${PROJECT_NAME}" ;
  mkdir -p "${PROJECT_NAME}/public" ;
  cd "${project_path}" || exit 1 ;

  # A generic project whose web server passes every request on to the site's service, the Node.js of the workspace
  # rule for a test suite run in the web container. The site keeps its own databases, so the project has none.
  ddev config --project-type=generic --webserver-type=nginx-fpm --docroot=public --project-name=${PROJECT_NAME} \
    --omit-containers=db --default-container-timeout=600 --nodejs-version=$(ddev_nodejs_version) < /dev/null || exit 1 ;
  budibase_write_ddev_config "${project_path}" "${version}" "${base_url}" "${install}" || exit 1 ;

  echo "Starting the project: the official image (budibase/budibase:${version}) is about 4 GB on disk the first time." ;
  ddev_up start -y < /dev/null || exit 1 ;
  echo "Waiting for the site: it starts its databases and services on the first start." ;
  budibase_wait || exit 1 ;

  if [ "${INSTALL}" == 'yes' ] ; then
    echo "Making the first account (an Admin) through the site's own API." ;
    budibase_site_api setup || { echo "The first account could not be made." ; exit 1 ; } ;
  fi
  if [ "${ADD_USERS}" == 'yes' ] ; then
    echo "Making the default accounts and the test app through the site's API." ;
    budibase_site_api accounts || { echo "The default accounts could not be made." ; exit 1 ; } ;
  fi

  echo "${doc_name} ${PROJECT_NAME} has been built: $(budibase_versions), at ${base_url}." ;
  if [ "${INSTALL}" == 'yes' ] && [ "${ADD_USERS}" == 'yes' ] ; then
    echo "The default accounts: administrator (Admin), creator (Creator of Webship Orders), appuser (App user of Webship Orders), each @example.com with the workspace's shared password; the test app: Orders of the workspace Webship Orders, at /app/webship-orders/orders." ;
  elif [ "${INSTALL}" == 'yes' ] ; then
    echo "The first account: administrator@example.com with the workspace's shared password; add the others with cmd-tools-budibase-cli.sh ${PROJECT_NAME} --add-users." ;
  else
    echo "The site as it comes (built without --install): open ${base_url} to make its first account in the browser." ;
  fi
  users=() ;

  if [ "${LAUNCH}" == 'yes' ] ; then
    ddev launch "${base_url}" ;
  fi

  cd ${WORKSPACE_ROOT}/${doc_name};
}

# Make the default accounts through the site's own API (an account that is there already gets its role and password
# back), and the workspace "Webship Orders" with its test app "Orders", published, with the accounts' access to it.
function add_budibase_users() {
  budibase_enter_project || return 1 ;
  if ! budibase_is_installed ; then
    echo "${PROJECT_NAME} has no first account (it was built without --install): build it again with --install." ;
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
  budibase_wait > /dev/null && budibase_site_api accounts || status=1 ;
  cd ${WORKSPACE_ROOT}/${doc_name};
  return ${status} ;
}

# Remove the default accounts creator and appuser through the site's API; the first account stays the Admin.
function cancel_budibase_users() {
  budibase_enter_project || return 1 ;
  if ! budibase_is_installed ; then
    echo "${PROJECT_NAME} has no first account (it was built without --install)." ;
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
  budibase_site_api cancel || status=1 ;
  cd ${WORKSPACE_ROOT}/${doc_name};
  return ${status} ;
}

# What cmd-tools-budibase-cli.sh does: the first of --exec, --restart, --logs, --counts, --tidy, --add-users,
# --cancel-users that was asked for; with none of them, what the site is.
function budibase_cli_tool() {
  trim_project_name ;
  budibase_enter_project || exit 1 ;

  if ! ddev describe -j 2>/dev/null | grep -q '"status":"running"' ; then
    ddev start -y < /dev/null || exit 1 ;
  fi

  if [ ! "${EXEC}" == '_none_' ] ; then
    ddev exec -s budibase --dir /app "${EXEC}" < /dev/null ;
    exit $? ;
  fi

  if [ "${RESTART}" == 'yes' ] ; then
    ddev restart < /dev/null > /dev/null && budibase_wait || exit 1 ;
    echo "${PROJECT_NAME} is running again: $(budibase_versions)." ;
  elif [ "${LOGS}" == 'yes' ] ; then
    ddev logs -s budibase --tail 200 < /dev/null | grep -v 'http.log.access' ;
  elif [ "${COUNTS}" == 'yes' ] ; then
    budibase_site_api counts ;
  elif [ "${TIDY}" == 'yes' ] ; then
    budibase_site_api tidy ;
  elif [ "${ADD_USERS}" == 'yes' ] ; then
    set_budibase_users ;
    add_budibase_users ;
  elif [ "${CANCEL_USERS}" == 'yes' ] ; then
    set_budibase_users ;
    cancel_budibase_users ;
  else
    echo "${doc_name}/${PROJECT_NAME}: $(budibase_versions)" ;
    echo "  the site:  $(budibase_base_url .)" ;
    if budibase_is_installed ; then
      echo "Accounts (each @example.com, the workspace's shared password):" ;
      echo "  administrator (Admin), creator (Creator of Webship Orders), appuser (App user of Webship Orders)" ;
      echo "  (cmd-tools-budibase-cli.sh ${PROJECT_NAME} --counts says what the site holds)" ;
    else
      echo "  the site as it comes (built without --install): no default accounts" ;
    fi
  fi
  cd ${WORKSPACE_ROOT}/${doc_name};
}

# The step pack in the testing stack of a Budibase site. The core's testing_configure calls this in the project folder
# once webship-js is scaffolded and before the dependencies are installed; for a project that is not one of this
# plugin's it changes nothing.
#
# It adds the pack to package.json, lists its step definitions in cucumber.js after webship-js's own, gives cucumber.js
# the tags that keep the pack's assertions that must fail out of a normal run, the manager account of the clean-up and
# the workspace of the test app, the browser messages that are not the app's fault, and the users registry of the default accounts (a handle a scenario reads, mapped to
# an account), and writes a first feature when the project has none of its own. Every part is skipped when it is
# already there, so a second run adds what the first missed and never resets a suite.
function testing_configure_budibase() {
  local project_path="$1";
  budibase_is_project "${project_path}" || return 0 ;
  if [ ! -f "${project_path}/cucumber.js" ] || [ ! -f "${project_path}/package.json" ] ; then
    echo "  Budibase: cucumber.js is not here yet — run the testing setup again once webship-js is scaffolded." ;
    return 1 ;
  fi

  echo "Adding the Budibase step pack (${BUDIBASE_STEPS_PACKAGE} ${BUDIBASE_STEPS_VERSION}).";
  set_budibase_users ;
  local registry="" user user_mail user_password ;
  for user in "${users[@]}" ; do
    user_mail="user_${user}_mail"; user_password="user_${user}_password";
    registry="${registry}${user}|${!user_mail}|${!user_password}"$'\n' ;
  done

  local site_name ;
  site_name="$(sed -n 's/^name:[[:space:]]*"\{0,1\}\([A-Za-z0-9._-]*\)"\{0,1\}[[:space:]]*$/\1/p' "${project_path}/.ddev/config.yaml" | head -n 1)" ;

  python3 - "${project_path}" "${BUDIBASE_STEPS_PACKAGE}" "${BUDIBASE_STEPS_VERSION}" 'CMS' "${registry}" "https://${site_name:-${PROJECT_NAME}}.ddev.site" <<'PYEOF' || return 1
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
        pad + "// The account that removes what a scenario made (the apps it created), through the site's API.",
        pad + "manager: process.env.MANAGER || 'administrator',",
    ]
    print('  cucumber.js: the manager account of the clean-up')
if not re.search(r"^[ \t]*workspace:", src, re.M):
    additions += [
        pad + "// The workspace of the test app \"Orders\" (cmd-tools-budibase-cli.sh --add-users makes both).",
        pad + "workspace: process.env.WORKSPACE || 'Webship Orders',",
    ]
if not re.search(r"^[ \t]*javascript:", src, re.M):
    additions += [
        pad + "// Not the app's fault, so left out: a visitor's browser logs the site's refusal of who the session is, an App",
        pad + "// user's the users table it may not read, and a refused sign-in: each a 403.",
        pad + "javascript: { mode: process.env.WEBSHIP_JS_ERROR_MODE || 'warn', levels: ['error'], ignore: 'Failed to load resource: the server responded with a status of 403', beforeScenario: false, afterScenario: true },",
    ]
if not re.search(r"^[ \t]*users:[ \t]*\{", src, re.M):
    rows = [r.split('|') for r in registry.splitlines() if r.strip()]
    additions += [
        pad + "// The users registry: a handle a scenario reads, mapped to an account of the site (the default accounts:",
        pad + "// cmd-tools-budibase-cli.sh --add-users). Override one with %s_<HANDLE>_EMAIL and %s_<HANDLE>_PASSWORD." % (prefix, prefix),
        pad + "users: {",
    ]
    for handle, mail, password in rows:
        env = '%s_%s' % (prefix, handle.upper())
        additions.append(pad + "  %s: { email: process.env.%s_EMAIL || '%s', password: process.env.%s_PASSWORD || '%s' }," % (handle, env, mail, env, password))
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
  local feature="${WORKSPACE_SCRIPTS}/plugins/budibase/site.feature" ;
  if [ -f "${feature}" ] && [ ! -f "${project_path}/tests/features/site.feature" ] ; then
    mkdir -p "${project_path}/tests/features" && cp "${feature}" "${project_path}/tests/features/site.feature" \
      && echo "  tests/features/site.feature: a first feature for the sign-in, the accounts and the test app" ;
  fi

  # The scenarios log in as the default accounts and use the test app: make sure a site with its first account has
  # them, once it answers again (installing the webship-js add-on restarts the project, and the site with it).
  if budibase_is_installed "${project_path}" ; then
    if ( cd "${project_path}" && budibase_wait > /dev/null 2>&1 && budibase_site_api accounts > /dev/null 2>&1 ) ; then
      echo "  the default accounts are in the site (${users[*]}), with the test app Orders of Webship Orders" ;
    else
      echo "  The default accounts could not be made: is the site running (ddev start in ${project_path})?" ;
    fi
  else
    echo "  ${PROJECT_NAME:-the site} has no first account (built without --install): the scenarios of tests/features/site.feature do not apply." ;
  fi
}
