import test from 'node:test';
import assert from 'node:assert';
import fs from 'fs';
import path from 'path';
import { spawnSync } from 'child_process';

import { register, assistantContext, PLATFORM, COMMANDS, AGENTS } from '../src/index';

// Compiled, these tests run from dist/tests, so the package root is one folder further up.
const PKG = fs.existsSync(path.join(__dirname, '..', 'package.json')) ? path.join(__dirname, '..') : path.join(__dirname, '..', '..');
const read = (f: string) => fs.readFileSync(path.join(PKG, f), 'utf8');
const manifest = JSON.parse(read('package.json')).workspacePlugin;

test('the manifest names the platform, and every file it names ships', () => {
  assert.strictEqual(manifest.name, PLATFORM);
  const named = [...manifest.commands.files, ...manifest.scripts.functions, ...manifest.scripts.args, ...manifest.scripts.machine,
    ...manifest.ai.agents, ...manifest.ai.skills, ...manifest.ai.commands, ...manifest.ai.prompts, ...manifest.features];
  for (const f of named) assert.ok(fs.existsSync(path.join(PKG, f)), `${f} is in the package`);
  assert.deepStrictEqual(manifest.commands.files.map((f: string) => path.basename(f)), COMMANDS);
  assert.deepStrictEqual(manifest.ai.agents.map((f: string) => path.basename(f, '.md')), AGENTS);
  assert.deepStrictEqual(manifest.commands.types, ['sites'], 'the commands go to sites folders only');
  const files: string[] = JSON.parse(read('package.json')).files;
  for (const f of named) assert.ok(files.includes(f.split('/')[0]), `${f} is published with the package`);
  // The machine files land side by side in core/scripts/plugins/nocobase/: no two may share a name.
  const names = manifest.scripts.machine.map((f: string) => path.basename(f));
  assert.strictEqual(new Set(names).size, names.length, 'the machine files have names of their own');
  assert.ok(names.includes('orders-page.sql'), 'the blocks of the test page go beside the site script');
});

test('every command finds the workspace by itself, names its folder, and sources its args from where the installer puts them', () => {
  for (const f of manifest.commands.files) {
    const src = read(f);
    assert.match(src, /^#!\/usr\/bin\/env bash/, `${f} is a bash script`);
    assert.match(src, /WORKSPACE_SCRIPTS="\$\{WORKSPACE_SCRIPTS:-\$\(cd "\$\(dirname "\$\{BASH_SOURCE\[0\]\}"\)\/\.\.\/core\/scripts" && pwd\)\}"/, `${f} locates the tooling from its own path`);
    assert.match(src, /workspace\.__WORKSPACE__\.settings\.yml/, `${f} loads the settings of the folder it is installed into`);
    assert.match(src, /source \$\{WORKSPACE_SCRIPTS\}\/plugins\/nocobase\/args\/arg-[a-z-]+\.sh \|\| exit 1 ;/, `${f} reads its arguments from the plugin's args`);
    assert.match(src, /^distribution_name="nocobase";$/m, `${f}: the user list of the core's tools is nocobase`);
    const last = src.trim().split('\n').pop() as string;
    assert.match(read('scripts/functions/fun-nocobase.sh'), new RegExp(`^function ${last.replace(/ ;$/, '')}\\(\\)`, 'm'), `${f} ends by calling a function the plugin defines`);
  }
  assert.match(read('commands/cmd-nocobase-project.sh'), /^# workspace-name: NocoBase/m, 'the builder carries the name the Build list shows');
  assert.doesNotMatch(read('commands/cmd-tools-nocobase-cli.sh'), /^# workspace-name:/m, 'a tool is not a builder');
});

test('every shell script and the site script parse, and the blocks of the test page are rows the site restores', () => {
  for (const f of [...manifest.commands.files, ...manifest.scripts.functions, ...manifest.scripts.args]) {
    const r = spawnSync('bash', ['-n', path.join(PKG, f)], { encoding: 'utf8' });
    assert.strictEqual(r.status, 0, `${f}: ${r.stderr}`);
  }
  const py = spawnSync('python3', ['-c', 'import ast, sys; ast.parse(open(sys.argv[1]).read())', path.join(PKG, 'scripts/app/nocobase-site.py')], { encoding: 'utf8' });
  assert.strictEqual(py.status, 0, py.stderr);
  const sql = read('scripts/app/orders-page.sql');
  assert.match(sql, /^BEGIN;$/m);
  assert.match(sql, /^COMMIT;$/m);
  assert.match(sql, /^DELETE FROM "flowModels" WHERE uid IN \(/m, 'safe to run again: it replaces its own rows');
  assert.match(sql, /"use":"TableBlockModel"/, 'a table block');
  assert.match(sql, /"collectionName":"orders"/, 'of the collection Orders');
  assert.doesNotMatch(sql, /INSERT INTO public\."(desktopRoutes|rolesDesktopRoutes|users|roles)"/, 'the menu item, the roles and the accounts come from the site\'s API');
  assert.doesNotMatch(sql, /password|token/i, 'no secret');
});

test('the claim file is the plugin\'s own name, and is a real overlay of the container tool: where the service answers, its release', () => {
  const src = read('scripts/functions/fun-nocobase.sh');
  assert.match(src, /\.ddev\/config\.nocobase\.yaml/, 'the file the core reads as the plugin\'s claim (#490): config.<plugin>.yaml');
  const yaml = (src.match(/config\.nocobase\.yaml" <<YAMLEOF\n([\s\S]*?)\nYAMLEOF/) || [])[1] || '';
  assert.match(yaml, /^web_environment:\n  - NOCOBASE_SERVICE=\$\{NOCOBASE_SERVICE\}\n  - NOCOBASE_VERSION=\$\{version\}\n  - NOCOBASE_URL=\$\{base_url\}\n  - NOCOBASE_INSTALLED=\$\{install\}$/m, 'the web container is told where the site answers');
  const compose = (src.match(/docker-compose\.nocobase\.yaml" <<YAMLEOF\n([\s\S]*?)\nYAMLEOF/) || [])[1] || '';
  assert.match(compose, /image: nocobase\/nocobase:\$\{version\}/, 'the Community Edition from its official image');
  assert.match(compose, /image: postgres:16/, 'its database from the official image');
  assert.match(compose, /mem_limit: \$\{NOCOBASE_MEMORY\}/, 'the site\'s container has a memory cap');
  assert.match(compose, /mem_limit: \$\{NOCOBASE_DB_MEMORY\}/, 'the database\'s container has a memory cap');
  assert.match(compose, /APP_KEY=\$\{app_key\}/, 'a key of the site\'s own, new for each build');
  assert.match(compose, /DB_DIALECT=postgres/);
  assert.doesNotMatch(compose, /LICENSE|licen[cs]e_key/i, 'no licence key');
  assert.match(src, /readonly NOCOBASE_MEMORY='1536m';/);
  assert.match(src, /readonly NOCOBASE_DB_MEMORY='512m';/);
  assert.match(src, /proxy_pass http:\/\/nocobase:80;/, 'the web server passes every request on to the site');
  assert.match(src, /proxy_set_header Upgrade \$http_upgrade;/, 'with the upgrade of its live connections');
  assert.match(src, /^function set_nocobase_users\(\) \{/m, 'the claim names a plugin with a user list: set_<plugin>_users');
});

test('the functions carry the names the core\'s tools look for, and build the site the official way', () => {
  const src = read('scripts/functions/fun-nocobase.sh');
  for (const fn of ['set_nocobase_users', 'add_nocobase_users', 'cancel_nocobase_users', 'testing_configure_nocobase', 'nocobase_build', 'nocobase_cli_tool']) {
    assert.match(src, new RegExp(`^function ${fn}\\(\\) \\{`, 'm'), `${fn} is defined`);
  }
  assert.match(src, /--project-type=generic --webserver-type=nginx-fpm --docroot=public/, 'a generic project whose web server passes requests on');
  assert.match(src, /--omit-containers=db/, 'the site keeps its own data');
  assert.match(src, /--nodejs-version=\$\(ddev_nodejs_version\)/, 'the project carries the Node.js of the workspace rule');
  assert.match(src, /readonly NOCOBASE_DEFAULT_VERSION='2\.2\.62';/, 'the current release');
  assert.match(src, /printf '%s\\n' "\$\{!password\}" \| ddev exec "python3/, 'the password goes to the site script on its standard input, never on a command line');
  assert.match(src, /ddev exec -s nocobase "cd \/app\/nocobase && yarn nocobase \$\{NOCOBASE_CLI\}"/, 'the site\'s CLI runs in the site\'s container');
  assert.match(src, /ddev exec -s nocobase-db "psql -q -v ON_ERROR_STOP=1 -U nocobase nocobase"/, 'the blocks of the test page go into the database in its container');
  assert.doesNotMatch(src, /ddev stop -y/, 'ddev stop takes no -y');
});

test('the help of --nocobase-cli says how to give options alone: joined to the flag with =', () => {
  // Python's argument parser takes a value that starts with a dash for an option: --nocobase-cli "--help" stops the tool.
  assert.match(read('scripts/args/arg-nocobase-cli.sh'), /A value that starts with a dash is joined to the flag with =\. Example: [^']*--nocobase-cli="--help"/);
  assert.ok(read('README.md').includes('--nocobase-cli="--help"'), 'the README shows it');
  assert.ok(read('ai/agents/nocobase-site-builder.md').includes('--nocobase-cli="--help"'), 'the site-builder agent shows it');
});

test('the site script is the step pack\'s: the accounts, the page, the counts and the tidy, through the site\'s own API', () => {
  const py = read('scripts/app/nocobase-site.py');
  assert.match(py, /'auth:signIn'/, 'it signs in as the first account');
  assert.match(py, /'users:create'/, 'the accounts through the site\'s API');
  assert.match(py, /'collections:create'/, 'the collection Orders');
  assert.match(py, /'desktopRoutes:create'/, 'the menu item of the page Orders, which gives the roles their access');
  assert.match(py, /dataSources\/main\/roles:update\?filterByTk=member/, 'the Member role views every record');
  assert.match(py, /password = sys\.stdin\.readline\(\)/, 'the password on standard input');
  for (const c of ['accounts', 'cancel', 'counts', 'tidy', 'has-page', 'make-page']) assert.ok(py.includes(`'${c}'`), `the command ${c}`);
});

test('each agent is a definition the AI Agents folder can list: named after its file, described, on the fable model', () => {
  for (const f of manifest.ai.agents) {
    const src = read(f);
    const head = src.split('\n---\n')[0];
    assert.match(head, /^---\n/, `${f} opens with frontmatter`);
    assert.match(head, new RegExp(`^name: ${path.basename(f, '.md')}$`, 'm'));
    assert.match(head, /^description: .{80,}$/m, `${f} says when to use it`);
    assert.match(head, /^model: fable$/m);
    assert.match(head, /^tools:\n(  - \S+\n?)+/m);
    assert.match(src, /cmd-tools-testing\.sh|cmd-nocobase-project\.sh/, `${f} names the plugin's commands`);
  }
  const tester = read('ai/agents/nocobase-tester.md');
  assert.match(tester, /Never create or delete an account in a suite/);
  assert.match(tester, /No platform name in a step phrase/);
  assert.match(tester, /Playwright MCP browser first/);
});

test('register() adds the assistant context and nothing else', () => {
  const calls: string[] = [];
  const api: any = { name: 'nocobase', addAssistantContext: (fn: () => string) => calls.push(fn()) };
  register(api);
  assert.strictEqual(calls.length, 1);
  assert.strictEqual(calls[0], assistantContext());
  for (const c of COMMANDS) assert.ok(calls[0].includes(c), `the assistant is told about ${c}`);
  for (const a of AGENTS) assert.ok(calls[0].includes(a), `the assistant is told about ${a}`);
});

test('the docs say container-based, name only what ships, and carry no personal value', () => {
  const docs = ['README.md', ...manifest.ai.agents, 'scripts/functions/fun-nocobase.sh', 'scripts/app/nocobase-site.py'];
  for (const f of docs) {
    const src = read(f);
    assert.doesNotMatch(src, /DDEV-only/i, `${f}: the workspace is container-based, DDEV by default`);
    assert.doesNotMatch(src, /\/home\/(?!YOUR_USER)[a-z]/, `${f} carries no personal path`);
    const mails = src.match(/[A-Za-z0-9._%+-]+@[A-Za-z0-9-]+\.[a-z]{2,}/g) || [];
    for (const m of mails) assert.match(m, /@example\.(com|org)$/, `${f}: ${m} is not an example address`);
  }
  for (const c of COMMANDS) assert.ok(read('README.md').includes(c), `the README lists ${c}`);
});
