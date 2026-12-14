import test from 'node:test';
import assert from 'node:assert';
import fs from 'fs';
import os from 'os';
import path from 'path';
import { spawnSync } from 'child_process';

// Compiled, these tests run from dist/tests, so the package root is one folder further up.
const PKG = fs.existsSync(path.join(__dirname, '..', 'package.json')) ? path.join(__dirname, '..') : path.join(__dirname, '..', '..');
const FUNCTIONS = path.join(PKG, 'scripts', 'functions', 'fun-contao.sh');

// The cucumber.js webship-js scaffolds, as far as the testing hook reads it.
const SCAFFOLD = `module.exports = {
  default: {
    requireModule: ['ts-node/register'],
    require: [
      'node_modules/webship-js/tests/step-definitions/**/*.js',          // Webship-js core step definitions.
      'tests/step-definitions/**/*.js',                                  // Your custom step definitions.
    ],
    paths: ['tests/features/**/*.feature'],
    worldParameters: {
      launchUrl: process.env.LAUNCH_URL || 'http://localhost:8080',
    },
  },
};
`;

/**
 * A project folder with the testing stack scaffolded, and the tooling folder the installer would have filled.
 * A Contao site carries the plugin's claim (.ddev/config.contao.yaml) and the site's console.
 */
function project(kind: 'contao' | 'drupal', { claim = true } = {}) {
  const root = fs.mkdtempSync(path.join(os.tmpdir(), 'contao-plugin-'));
  const dir = path.join(root, 'dev', 'site1');
  fs.mkdirSync(path.join(dir, '.ddev'), { recursive: true });
  fs.writeFileSync(path.join(dir, '.ddev', 'config.yaml'), `name: site1\ntype: ${kind === 'contao' ? 'php' : 'drupal11'}\ndocroot: ${kind === 'contao' ? 'public' : 'web'}\n`);
  if (kind === 'contao') {
    fs.mkdirSync(path.join(dir, 'vendor', 'bin'), { recursive: true });
    fs.writeFileSync(path.join(dir, 'vendor', 'bin', 'contao-console'), '#!/usr/bin/env php\n');
    fs.writeFileSync(path.join(dir, 'composer.json'), JSON.stringify({ require: { 'contao/manager-bundle': '5.7.*' } }));
    if (claim) fs.writeFileSync(path.join(dir, '.ddev', 'config.contao.yaml'), 'web_environment:\n  - WEBSHIP_PLATFORM=contao\n');
  }
  fs.writeFileSync(path.join(dir, 'cucumber.js'), SCAFFOLD);
  fs.writeFileSync(path.join(dir, 'package.json'), JSON.stringify({ name: 'site1', devDependencies: { 'webship-js': '^2.0.6' } }, null, 2));
  const scripts = path.join(root, 'core', 'scripts');
  fs.mkdirSync(path.join(scripts, 'plugins', 'contao'), { recursive: true });
  for (const f of ['testing/site.feature', 'scripts/site/contao-data.php']) fs.copyFileSync(path.join(PKG, f), path.join(scripts, 'plugins', 'contao', path.basename(f)));
  return { root, dir, scripts };
}

/**
 * Run bash with the plugin's functions sourced and `ddev` replaced by a recorder that logs each call, the settings the
 * site's data script would read, and the mode of the settings file.
 */
function bash(script: string, env: Record<string, string> = {}) {
  const fake = 'ddev() { echo "ddev $*" >> "${DDEV_LOG:-/dev/null}" ; if [ "$1" == "exec" ] && [ -f var/webship-workspace-data.json ] ; then cat var/webship-workspace-data.json >> "${DDEV_LOG:-/dev/null}" ; echo >> "${DDEV_LOG:-/dev/null}" ; echo "mode $(stat -c %a var/webship-workspace-data.json)" >> "${DDEV_LOG:-/dev/null}" ; fi ; return 0 ; }';
  return spawnSync('bash', ['-c', `${fake}\nsource ${FUNCTIONS}\n${script}`], { encoding: 'utf8', env: { ...process.env, ...env } });
}

const job = (log: string) => JSON.parse(fs.readFileSync(log, 'utf8').split('\n').find((l) => l.startsWith('{')) as string);

test('the default accounts are the three the step pack names, with example addresses', () => {
  const r = bash('set_contao_users ; for u in "${users[@]}" ; do n="user_${u}_name" ; m="user_${u}_mail" ; p="user_${u}_password" ; echo "${!n}|${!m}|${!p}" ; done');
  assert.strictEqual(r.status, 0, r.stderr);
  const rows = r.stdout.trim().split('\n').map((l) => l.split('|'));
  assert.deepStrictEqual(rows.map((x) => x[0]), ['administrator', 'editor', 'member']);
  for (const [name, mail, password] of rows) {
    assert.strictEqual(mail, `${name}@example.com`);
    assert.ok(password.length >= 8);
  }
});

test('the accounts are written through the site\'s data script, each with its kind, and removed through it', () => {
  const p = project('contao');
  const log = path.join(p.root, 'ddev.log');
  const env = { WORKSPACE_ROOT: p.root, WORKSPACE_SCRIPTS: p.scripts, doc_name: 'dev', PROJECT_NAME: 'site1', DDEV_LOG: log };
  let r = bash('set_contao_users ; add_contao_users', env);
  assert.strictEqual(r.status, 0, r.stderr + r.stdout);
  const calls = fs.readFileSync(log, 'utf8');
  assert.match(calls, /^ddev exec php var\/webship-workspace-data\.php var\/webship-workspace-data\.json$/m);
  assert.match(calls, /^mode 600$/m, 'the settings, with the passwords, are readable by their owner only');
  let written = job(log);
  assert.strictEqual(written.action, 'save');
  assert.deepStrictEqual(written.accounts.map((a: any) => [a.username, a.email, a.kind]), [
    ['administrator', 'administrator@example.com', 'administrator'],
    ['editor', 'editor@example.com', 'editor'],
    ['member', 'member@example.com', 'member'],
  ]);
  assert.ok(written.accounts.every((a: any) => a.password.length >= 8));
  assert.deepStrictEqual(fs.readdirSync(path.join(p.dir, 'var')), [], 'the script and its settings are gone after the call');
  fs.writeFileSync(log, '');
  r = bash('set_contao_users ; cancel_contao_users', env);
  assert.strictEqual(r.status, 0, r.stderr + r.stdout);
  written = job(log);
  assert.strictEqual(written.action, 'delete');
  assert.deepStrictEqual(written.accounts.map((a: any) => a.username), ['administrator', 'editor', 'member']);
});

test('the claim of the plugin is a DDEV config overlay that names the platform, with a memory cap beside it', () => {
  const p = project('contao', { claim: false });
  const r = bash(`cd ${p.dir} && contao_write_ddev_files`);
  assert.strictEqual(r.status, 0, r.stderr);
  assert.match(fs.readFileSync(path.join(p.dir, '.ddev', 'config.contao.yaml'), 'utf8'), /^web_environment:\n  - WEBSHIP_PLATFORM=contao$/m);
  assert.match(fs.readFileSync(path.join(p.dir, '.ddev', 'docker-compose.contao-memory.yaml'), 'utf8'), /mem_limit: 1024m/);
  assert.strictEqual(bash(`contao_is_project ${p.dir}`).status, 0, 'a claimed project is a Contao project');
});

test('a php project is a Contao project by the plugin\'s claim, or by the site\'s console and the Managed Edition', () => {
  const claimed = project('contao');
  assert.strictEqual(bash(`contao_is_project ${claimed.dir}`).status, 0);
  const unclaimed = project('contao', { claim: false });
  assert.strictEqual(bash(`contao_is_project ${unclaimed.dir}`).status, 0, 'the console and the Managed Edition say so');
  const other = project('drupal');
  assert.notStrictEqual(bash(`contao_is_project ${other.dir}`).status, 0);
});

test('the testing hook adds the step pack, the users registry, the back end, the tags and a first feature to a Contao project, once', () => {
  const p = project('contao');
  const log = path.join(p.root, 'ddev.log');
  const run = () => bash(`cd ${p.dir} && testing_configure_contao ${p.dir}`, { WORKSPACE_ROOT: p.root, WORKSPACE_SCRIPTS: p.scripts, doc_name: 'dev', PROJECT_NAME: 'site1', DDEV_LOG: log });
  const r = run();
  assert.strictEqual(r.status, 0, r.stderr + r.stdout);
  const pkg = JSON.parse(fs.readFileSync(path.join(p.dir, 'package.json'), 'utf8'));
  assert.strictEqual(pkg.devDependencies['@webship-js/contao-steps'], '^2.0.0');
  assert.strictEqual(pkg.devDependencies['webship-js'], '^2.0.6', 'what was there stays');
  const cucumber = fs.readFileSync(path.join(p.dir, 'cucumber.js'), 'utf8');
  const lines = cucumber.split('\n');
  const core = lines.findIndex((l) => l.includes('node_modules/webship-js/tests/step-definitions'));
  assert.strictEqual(lines[core + 1], "      'node_modules/@webship-js/contao-steps/tests/step-definitions/**/*.js',", 'the pack is listed right after webship-js');
  assert.match(cucumber, /editor: \{ username: process\.env\.CONTAO_EDITOR_USERNAME \|\| 'editor', password: process\.env\.CONTAO_EDITOR_PASSWORD \|\| '[^']+', area: 'back end' \},/);
  assert.match(cucumber, /member: \{ username: process\.env\.CONTAO_MEMBER_USERNAME \|\| 'member', password: process\.env\.CONTAO_MEMBER_PASSWORD \|\| '[^']+', area: 'front end' \},/);
  assert.match(cucumber, /backEndPath: process\.env\.BACK_END_PATH \|\| '\/contao',/);
  assert.match(cucumber, /memberLoginPath: process\.env\.MEMBER_LOGIN_PATH \|\| '\/member-login',/);
  assert.match(cucumber, /tags: process\.env\.CUCUMBER_TAGS \|\| 'not @wip and not @must-fail',/);
  // Still a module node can load, with the registry where webship-js reads it.
  const loaded = spawnSync(process.execPath, ['-e', `const c = require(${JSON.stringify(path.join(p.dir, 'cucumber.js'))}).default; console.log(JSON.stringify([c.require, Object.keys(c.worldParameters.users), c.tags, c.worldParameters.backEndPath, c.worldParameters.users.member.area]))`], { encoding: 'utf8', env: { ...process.env, LAUNCH_URL: 'https://site1.ddev.site' } });
  assert.strictEqual(loaded.status, 0, loaded.stderr);
  const [requires, handles, tags, backEnd, area] = JSON.parse(loaded.stdout);
  assert.strictEqual(requires.length, 3);
  assert.deepStrictEqual(handles, ['administrator', 'editor', 'member']);
  assert.match(tags, /not @must-fail/);
  assert.strictEqual(backEnd, '/contao');
  assert.strictEqual(area, 'front end');
  assert.ok(fs.existsSync(path.join(p.dir, 'tests', 'features', 'site.feature')));
  assert.match(fs.readFileSync(log, 'utf8'), /"username": "member", "name": "Member", "email": "member@example\.com"/, 'the site gets the default accounts');
  // Again, after a person changed the feature: nothing is doubled, nothing is reset.
  fs.writeFileSync(path.join(p.dir, 'tests', 'features', 'site.feature'), 'Feature: mine\n');
  assert.strictEqual(run().status, 0);
  assert.strictEqual(fs.readFileSync(path.join(p.dir, 'cucumber.js'), 'utf8'), cucumber);
  assert.strictEqual(fs.readFileSync(path.join(p.dir, 'tests', 'features', 'site.feature'), 'utf8'), 'Feature: mine\n');
});

test('in a site whose package.json is a module, cucumber.js becomes an ES module and tests/ stays CommonJS, once', () => {
  const p = project('contao');
  fs.writeFileSync(path.join(p.dir, 'package.json'), JSON.stringify({ name: 'site1', private: true, type: 'module', devDependencies: { 'webship-js': '^2.0.16' } }, null, 2));
  const run = () => bash(`cd ${p.dir} && testing_configure_contao ${p.dir}`, { WORKSPACE_ROOT: p.root, WORKSPACE_SCRIPTS: p.scripts, doc_name: 'dev', PROJECT_NAME: 'site1' });
  const r = run();
  assert.strictEqual(r.status, 0, r.stderr + r.stdout);
  const src = fs.readFileSync(path.join(p.dir, 'cucumber.js'), 'utf8');
  assert.match(src, /^const config = \{/m);
  assert.doesNotMatch(src, /module\.exports/);
  assert.match(src, /\nexport default config\.default;\n$/);
  assert.deepStrictEqual(JSON.parse(fs.readFileSync(path.join(p.dir, 'tests', 'package.json'), 'utf8')), { type: 'commonjs' });
  const url = 'file://' + path.join(p.dir, 'cucumber.js');
  const loaded = spawnSync(process.execPath, ['--input-type=module', '-e', `const c = (await import(${JSON.stringify(url)})).default; console.log(JSON.stringify([c.require.length, Object.keys(c.worldParameters.users), c.tags]))`], { encoding: 'utf8', env: { ...process.env, LAUNCH_URL: 'https://site1.ddev.site' } });
  assert.strictEqual(loaded.status, 0, loaded.stderr);
  const [requires, handles, tags] = JSON.parse(loaded.stdout);
  assert.strictEqual(requires, 3);
  assert.deepStrictEqual(handles, ['administrator', 'editor', 'member']);
  assert.match(tags, /not @must-fail/);
  assert.strictEqual(run().status, 0);
  assert.strictEqual(fs.readFileSync(path.join(p.dir, 'cucumber.js'), 'utf8'), src);
});

test('the testing hook leaves a project of another platform alone', () => {
  const p = project('drupal');
  const r = bash(`cd ${p.dir} && testing_configure_contao ${p.dir}`, { WORKSPACE_ROOT: p.root, WORKSPACE_SCRIPTS: p.scripts, doc_name: 'dev', PROJECT_NAME: 'site1' });
  assert.strictEqual(r.status, 0);
  assert.strictEqual(r.stdout, '');
  assert.strictEqual(fs.readFileSync(path.join(p.dir, 'cucumber.js'), 'utf8'), SCAFFOLD);
  assert.ok(!fs.existsSync(path.join(p.dir, 'tests')));
});

test('the console tool refuses a project that is not Contao', () => {
  const p = project('drupal');
  const r = bash('PROJECT_NAME=site1 ; RUN="contao:user:list" ; trim_project_name() { :; } ; contao_cli_tool', { WORKSPACE_ROOT: p.root, doc_name: 'dev' });
  assert.strictEqual(r.status, 1);
  assert.match(r.stdout, /is not a Contao project/);
});

test('the first feature names no platform in a step, and no password', () => {
  const feature = fs.readFileSync(path.join(PKG, 'testing', 'site.feature'), 'utf8');
  const steps = feature.split('\n').filter((l) => /^\s*(Given|When|Then|And|But) /.test(l));
  assert.ok(steps.length >= 10);
  for (const s of steps) assert.doesNotMatch(s, /contao/i, s);
  assert.doesNotMatch(feature, /dD\.123123ddd/, 'no password of an account');
  assert.doesNotMatch(feature, /webship-workspace-data/i, 'a suite never creates an account');
});
