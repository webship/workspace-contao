#!/usr/bin/env bash

# Contao for the Webship Workspace: build a site of the Managed Edition (with the test content of the
# step pack on request), run the site's console on it, add its default accounts, and wire its step
# pack into the testing setup.
#
# Placed by `plugins.sh --install contao` in core/scripts/plugins/contao/functions/, where bootstrap
# sources it after the core's own functions; the site's data script (scripts/site/ in the package)
# is placed beside it, in core/scripts/plugins/contao/. Everything runs in the project's container
# (DDEV by default: `ddev composer …`, `ddev exec vendor/bin/contao-console …`), never on the host.
# DDEV has no project type of its own for the platform, so the project is of type php with the
# public docroot, and the builder leaves the plugin's claim in it: .ddev/config.contao.yaml, a DDEV
# config overlay that names the platform in the web container's environment. The core's Tests and
# Users menus give a project the test users of the plugin that claims it.
#
# Four names are the ones the core's tools look for:
#   set_contao_users          the default accounts            (cmd-tools-add-users.sh <project> contao)
#   add_contao_users          create them through the site    (the same tool, and --add-users of the builder)
#   cancel_contao_users       delete them                     (cmd-tools-cancel-users.sh <project> contao)
#   testing_configure_contao  the step pack in the testing stack (cmd-tools-testing.sh <project>)

# The step pack a Contao site is tested with, and the release line it is required at.
readonly CONTAO_STEPS_PACKAGE='@webship-js/contao-steps';
readonly CONTAO_STEPS_VERSION='^2.0.0';

# The release lines of the Managed Edition the builder knows: the long-term support line first.
readonly CONTAO_DEFAULT_VERSION='5.7';

# The default accounts, the ones a scenario logs in as. Accounts are configuration, created once on
# the site; a test suite never creates or deletes one.
#   administrator  a back-end administrator
#   editor         a back-end user of the "Editors" group (articles, news, events and files)
#   member         a front-end member of the "Members" group
function set_contao_users() {
  users=(administrator editor member);
  local user ;
  for user in "${users[@]}" ; do
    printf -v "user_${user}_name" '%s' "${user}" ;
    printf -v "user_${user}_mail" '%s' "${user}@example.com" ;
    printf -v "user_${user}_password" '%s' 'dD.123123ddd' ;
  done
}

# Is this folder a Contao site? A container project the builder claimed (.ddev/config.contao.yaml),
# or one with the site's console and the Managed Edition in its composer.json.
function contao_is_project() {
  local project_path="$1";
  [ -f "${project_path}/.ddev/config.yaml" ] || return 1 ;
  [ -f "${project_path}/.ddev/config.contao.yaml" ] && return 0 ;
  [ -f "${project_path}/vendor/bin/contao-console" ] && grep -q '"contao/manager-bundle"' "${project_path}/composer.json" 2>/dev/null ;
}

# Go to the project a tool was asked about, or say why not.
function contao_enter_project() {
  local project_path="${WORKSPACE_ROOT}/${doc_name}/${PROJECT_NAME}";
  if [ ! -d "${project_path}" ] ; then
    echo "No project ${PROJECT_NAME} in ${WORKSPACE_ROOT}/${doc_name}." ;
    return 1 ;
  fi
  if ! contao_is_project "${project_path}" ; then
    echo "${doc_name}/${PROJECT_NAME} is not a Contao project (it has no site console and no Managed Edition)." ;
    return 1 ;
  fi
  cd "${project_path}" || return 1 ;
}

# The claim of the plugin on the project, and the cap of the web container's memory: a DDEV config
# overlay that names the platform in the web container's environment, and a compose file with the
# memory limits (a site of the Managed Edition runs well in 1 GB).
function contao_write_ddev_files() {
  cat > .ddev/config.contao.yaml <<'YAMLEOF'
# Written by the Contao plugin of the Webship Workspace: its claim on this project (the Tests and
# Users menus give it the plugin's test users). A DDEV config overlay: it only names the platform in
# the web container's environment.
web_environment:
  - WEBSHIP_PLATFORM=contao
YAMLEOF
  cat > .ddev/docker-compose.contao-memory.yaml <<'YAMLEOF'
# Written by the Contao plugin of the Webship Workspace: the memory caps of the site's containers.
services:
  web:
    mem_limit: 1024m
  db:
    mem_limit: 512m
YAMLEOF
}

# Run the site's data script (core/scripts/plugins/contao/contao-data.php) in the container with a
# settings file: the JSON on standard input, written to var/ readable by its owner only, removed
# with the script after the call. Runs in the project folder.
function contao_write_data() {
  local script="var/webship-workspace-data.php" settings="var/webship-workspace-data.json" ;
  mkdir -p var ;
  ( umask 077 ; cat > "${settings}" ) || return 1 ;
  cp "${WORKSPACE_SCRIPTS}/plugins/contao/contao-data.php" "${script}" || { rm -f "${settings}" ; return 1 ; } ;
  ddev exec php "${script}" "${settings}" < /dev/null ;
  local rc=$? ;
  rm -f "${script}" "${settings}" ;
  return ${rc} ;
}

# The default accounts as a JSON list for the data script, from the list loaded by set_contao_users.
function contao_accounts_json() {
  local action="$1" user user_name user_mail user_password lines="" ;
  for user in "${users[@]}" ; do
    user_name="user_${user}_name"; user_mail="user_${user}_mail"; user_password="user_${user}_password";
    lines="${lines}${user}|${!user_name}|${!user_mail}|${!user_password}"$'\n' ;
  done
  printf '%s' "${lines}" | python3 -c '
import json, sys
kinds = {"administrator": "administrator", "member": "member"}
accounts = []
for line in sys.stdin.read().splitlines():
    if not line.strip():
        continue
    handle, name, mail, password = (line.split("|") + ["", "", "", ""])[:4]
    accounts.append({"username": name, "name": name.capitalize(), "email": mail, "password": password, "kind": kinds.get(handle, "editor")})
print(json.dumps({"action": sys.argv[1], "accounts": accounts}))' "${action}" ;
}

# Build a Contao site from nothing: the container, the Managed Edition made with Composer, and with
# --install its database, the workspace account as the first administrator and what was asked.
function contao_build() {
  trim_project_name ;
  local base_url="https://${PROJECT_NAME}.ddev.site" ;
  local php_version="${PHP_VERSION:-${site_php_version:-8.4}}" ;
  local version="${VERSION:-${CONTAO_DEFAULT_VERSION}}" ;

  cd ${WORKSPACE_ROOT}/${doc_name} || exit 1 ;

  drop_database ;
  rm -rf "${PROJECT_NAME}" ;
  mkdir -p "${PROJECT_NAME}" ;
  cd ${WORKSPACE_ROOT}/${doc_name}/${PROJECT_NAME} || exit 1 ;

  # DDEV has no project type for the platform: php with the public docroot. The folder it makes for
  # the docroot goes again: the Managed Edition is made in an empty folder.
  ddev config --project-type=php --docroot=public --project-name=${PROJECT_NAME} \
    --nodejs-version=$(ddev_nodejs_version) --php-version=${php_version} --auto || exit 1 ;
  rmdir public 2>/dev/null ;
  contao_write_ddev_files ;
  ddev_up start -y || exit 1 ;

  # The Managed Edition, with Composer in the web container; its own setup (contao-setup) runs at
  # the end of the install.
  ddev composer create-project --no-interaction --prefer-dist "contao/managed-edition:${version}.*" < /dev/null \
    || { echo "composer create-project contao/managed-edition:${version}.* failed." ; exit 1 ; } ;

  # The database of the DDEV project, and its mail catcher for the mail the site sends.
  printf '%s\n' 'DATABASE_URL=mysql://db:db@db:3306/db' 'MAILER_DSN=smtp://localhost:1025' >> .env.local ;

  if [ "${INSTALL}" == 'yes' ] ; then
    ddev exec vendor/bin/contao-console contao:migrate --no-interaction --with-deletes < /dev/null > /dev/null \
      || { echo "The migrations failed." ; exit 1 ; } ;
    # The workspace account, as the first administrator of the back end.
    python3 -c 'import json, sys; print(json.dumps({"action": "save", "accounts": [{"username": sys.argv[1], "name": sys.argv[1], "email": sys.argv[2], "password": sys.argv[3], "kind": "administrator"}]}))' \
      "${account_name}" "${account_mail}" "${account_pass}" | contao_write_data > /dev/null \
      || { echo "The workspace account could not be written." ; exit 1 ; } ;
    if [ "${TEST_CONTENT}" == 'yes' ] ; then
      echo '{"files": true}' | contao_write_data > /dev/null || { echo "The files of the test content could not be written." ; exit 1 ; } ;
      ddev exec vendor/bin/contao-console contao:filesync < /dev/null > /dev/null ;
      echo '{"content": true}' | contao_write_data > /dev/null || { echo "The test content could not be written." ; exit 1 ; } ;
    fi
    if [ "${ADD_USERS}" == 'yes' ] ; then
      set_contao_users ;
      add_contao_users ;
      cd ${WORKSPACE_ROOT}/${doc_name}/${PROJECT_NAME} || exit 1 ;
    fi
    ddev exec vendor/bin/contao-console cache:clear --no-warmup < /dev/null > /dev/null ;
  elif [ "${ADD_USERS}" == 'yes' ] || [ "${TEST_CONTENT}" == 'yes' ] ; then
    echo "--add-users and --test-content need --install: there is no database to write to yet." ;
  fi

  local release ;
  release="$(ddev exec vendor/bin/contao-console --version < /dev/null 2>/dev/null | tr -d '\r' | grep -oE '[0-9]+\.[0-9]+\.[0-9]+' | head -1)" ;
  if [ "${INSTALL}" == 'yes' ] ; then
    echo "${doc_name} ${PROJECT_NAME} has been installed: Contao ${release}.";
    echo "Go to ${base_url}/contao and log in as ${account_name}";
  else
    echo "${doc_name} ${PROJECT_NAME} is ready: Contao ${release}, its database not set up yet (--install).";
    echo "Go to ${base_url}/contao/install";
  fi

  if [ "${LAUNCH}" == 'yes' ] ; then
    ddev launch ;
  fi

  cd ${WORKSPACE_ROOT}/${doc_name};
}

# Create the default accounts through the site. An account that is already there gets its password
# back. The list is loaded by the caller (set_contao_users): the core's add_users, the builder, the
# console tool.
function add_contao_users() {
  contao_enter_project || return 1 ;
  local user user_name user_mail user_password ;
  for user in "${users[@]}" ; do
    user_name="user_${user}_name"; user_mail="user_${user}_mail"; user_password="user_${user}_password";

    echo " ---------------------------------------------------------------- ";
    echo "      User name: ${!user_name}";
    echo "      User mail: ${!user_mail}";
    echo "  User password: ${!user_password}";
    echo " ================================================================= ";
  done
  contao_accounts_json save | contao_write_data ;
  local rc=$? ;
  cd ${WORKSPACE_ROOT}/${doc_name};
  return ${rc} ;
}

# Delete the default accounts.
function cancel_contao_users() {
  contao_enter_project || return 1 ;
  local user user_name ;
  for user in "${users[@]}" ; do
    user_name="user_${user}_name";
    echo " ---------------------------------------------------------------- ";
    echo "      User name: ${!user_name}";
    echo " ================================================================= ";
  done
  contao_accounts_json delete | contao_write_data ;
  local rc=$? ;
  cd ${WORKSPACE_ROOT}/${doc_name};
  return ${rc} ;
}

# What cmd-tools-contao-cli.sh does: the first of --run, --update, --add-users, --cancel-users that
# was asked for; with none of them, what the site is.
function contao_cli_tool() {
  trim_project_name ;
  contao_enter_project || exit 1 ;

  if ! ddev describe -j 2>/dev/null | grep -q '"status":"running"' ; then
    ddev start -y < /dev/null || exit 1 ;
  fi

  if [ ! "${RUN}" == '_none_' ] ; then
    # Unquoted on purpose: --run "contao:user:list --column=username" is a command and its arguments.
    ddev exec vendor/bin/contao-console ${RUN} < /dev/null ;
    exit $? ;
  fi

  if [ "${UPDATE}" == 'yes' ] ; then
    ddev composer update --no-interaction < /dev/null ;
    ddev exec vendor/bin/contao-console contao:migrate --no-interaction < /dev/null ;
  elif [ "${ADD_USERS}" == 'yes' ] ; then
    set_contao_users ;
    add_contao_users ;
  elif [ "${CANCEL_USERS}" == 'yes' ] ; then
    set_contao_users ;
    cancel_contao_users ;
  else
    echo "${doc_name}/${PROJECT_NAME}: Contao $(ddev exec vendor/bin/contao-console --version < /dev/null 2>/dev/null | tr -d '\r' | grep -oE '[0-9]+\.[0-9]+\.[0-9]+' | head -1) at https://${PROJECT_NAME}.ddev.site (back end: /contao)" ;
    echo "" ; echo "Accounts:" ;
    echo '{"action": "list"}' | contao_write_data ;
  fi
  cd ${WORKSPACE_ROOT}/${doc_name};
}

# The step pack in the testing stack of a Contao project. The core's testing_configure calls this in
# the project folder once webship-js is scaffolded and before the dependencies are installed; for a
# project that is not Contao it changes nothing.
#
# It adds the pack to package.json, lists its step definitions in cucumber.js after webship-js's
# own, gives cucumber.js the users registry of the default accounts (a handle a scenario reads,
# mapped to an account and where it logs in; never the workspace account), the back end and the
# member login page of the test content, and the tags that keep the pack's must-fail lane out of a
# normal run, and writes a first feature when the project has none of its own. Every part is
# skipped when it is already there, so a second run adds what the first missed and never resets a
# suite.
function testing_configure_contao() {
  local project_path="$1";
  contao_is_project "${project_path}" || return 0 ;
  if [ ! -f "${project_path}/cucumber.js" ] || [ ! -f "${project_path}/package.json" ] ; then
    echo "  Contao: cucumber.js is not here yet — run the testing setup again once webship-js is scaffolded." ;
    return 1 ;
  fi

  echo "Adding the Contao step pack (${CONTAO_STEPS_PACKAGE} ${CONTAO_STEPS_VERSION}).";
  set_contao_users ;
  local registry="" user user_name user_password area ;
  for user in "${users[@]}" ; do
    user_name="user_${user}_name"; user_password="user_${user}_password";
    area='back end' ; [ "${user}" == 'member' ] && area='front end' ;
    registry="${registry}${user}|${!user_name}|${!user_password}|${area}"$'\n' ;
  done

  python3 - "${project_path}" "${CONTAO_STEPS_PACKAGE}" "${CONTAO_STEPS_VERSION}" 'CONTAO' "${registry}" <<'PYEOF' || return 1
import json, re, sys

project, pack, version, prefix, registry = sys.argv[1:6]

# package.json: the pack as a dev dependency, at the release line this plugin was proven on.
pkg_file = project + '/package.json'
pkg = json.load(open(pkg_file))
if pack not in pkg.get('dependencies', {}) and pack not in pkg.get('devDependencies', {}):
    pkg.setdefault('devDependencies', {})[pack] = version
    open(pkg_file, 'w').write(json.dumps(pkg, indent=4) + '\n')
    print('  package.json: %s %s' % (pack, version))

# cucumber.js: the pack's step definitions after webship-js's own, the users registry, the back end
# and the member login page, and the tags of the pack's must-fail lane.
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
            pad + "// The assertions that must fail are no part of a normal run.",
            pad + "tags: process.env.CUCUMBER_TAGS || 'not @wip and not @must-fail',",
        ]
        src = src[:default.end()] + '\n' + '\n'.join(block) + src[default.end():]
        print('  cucumber.js: the tags that keep the must-fail lane out of a normal run')

world = re.search(r"^([ \t]*)worldParameters:[ \t]*\{[ \t]*$", src, re.M)
if not world:
    sys.exit("  cucumber.js has no worldParameters block to add the users registry to.")
pad = world.group(1) + '  '
additions = []
if not re.search(r"^[ \t]*backEndPath:", src, re.M):
    additions += [
        pad + "// The back end, and the front-end page with the member login (the test content's).",
        pad + "backEndPath: process.env.BACK_END_PATH || '/contao',",
        pad + "memberLoginPath: process.env.MEMBER_LOGIN_PATH || '/member-login',",
    ]
    print('  cucumber.js: the back end and the member login page (/contao, /member-login)')
if not re.search(r"^[ \t]*users:[ \t]*\{", src, re.M):
    rows = [r.split('|') for r in registry.splitlines() if r.strip()]
    additions += [
        pad + "// The users registry: a handle a scenario reads, mapped to an account of this site and the area",
        pad + "// it logs in to (the default accounts: cmd-tools-contao-cli.sh --add-users). Override one with",
        pad + "// %s_<HANDLE>_USERNAME and %s_<HANDLE>_PASSWORD." % (prefix, prefix),
        pad + "users: {",
    ]
    for handle, username, password, area in rows:
        env = '%s_%s' % (prefix, handle.upper())
        additions.append(pad + "  %s: { username: process.env.%s_USERNAME || '%s', password: process.env.%s_PASSWORD || '%s', area: '%s' }," % (handle, env, username, env, password, area))
    additions.append(pad + "},")
    print('  cucumber.js: the users registry (%s)' % ', '.join(r[0] for r in rows))
if additions:
    src = src[:world.end()] + '\n' + '\n'.join(additions) + src[world.end():]

# A site whose package.json says "type": "module" makes node read every .js file of it as an ES
# module: the CommonJS cucumber.js the scaffold writes cannot load there, and neither can the step
# definitions under tests/. cucumber.js becomes an ES module that exports the same default profile,
# and tests/ gets a package.json of its own that keeps its .js files CommonJS.
if pkg.get('type') == 'module':
    if re.search(r"^module\.exports\s*=\s*\{", src, re.M) and not re.search(r"^export default ", src, re.M):
        src = re.sub(r"^module\.exports\s*=\s*\{", "// The site's package.json says \"type\": \"module\": this file is an ES module, the profiles stay as they were.\nconst config = {", src, count=1, flags=re.M)
        src = src.rstrip() + '\n\nexport default config.default;\n'
        print('  cucumber.js: an ES module (the package.json of the site says "type": "module")')
    tests_pkg = project + '/tests/package.json'
    try:
        open(tests_pkg)
    except OSError:
        import os
        os.makedirs(project + '/tests', exist_ok=True)
        open(tests_pkg, 'w').write(json.dumps({'type': 'commonjs'}, indent=2) + '\n')
        print('  tests/package.json: the step definitions under tests/ stay CommonJS')

if src != before:
    open(cucumber_file, 'w').write(src)
PYEOF

  # A first feature, when the project has none for the site yet: the front page, the back end's
  # login, each default account logging in and out, an address the site does not have.
  local feature="${WORKSPACE_SCRIPTS}/plugins/contao/site.feature" ;
  if [ -f "${feature}" ] && [ ! -f "${project_path}/tests/features/site.feature" ] ; then
    mkdir -p "${project_path}/tests/features" && cp "${feature}" "${project_path}/tests/features/site.feature" \
      && echo "  tests/features/site.feature: a first feature for the site" ;
  fi

  # The scenarios log in as the default accounts: make sure the site has them.
  if ( add_contao_users > /dev/null 2>&1 ) ; then
    echo "  the default accounts are on the site (${users[*]})" ;
  else
    echo "  The default accounts could not be written: set up the database first (bash cmd-tools-contao-cli.sh ${PROJECT_NAME} --run \"contao:migrate --no-interaction\")." ;
  fi
}
