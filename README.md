# @webship.co/workspace-nocobase

<!-- links:start -->
**Links:** [npm](https://www.npmjs.com/package/@webship.co/workspace-nocobase) · [GitHub](https://github.com/webship/workspace-nocobase) · [Issues](https://github.com/webship/workspace-nocobase/issues) · [Releases](https://github.com/webship/workspace-nocobase/releases) · [Webship Workspace](https://webship.co/docs/webship-workspace/1.0.x)
<!-- links:end -->

NocoBase for the [Webship Workspace](https://github.com/webship/workspace) dashboard: a builder that makes a real
site of the open-source low-code app builder in containers (its Community Edition from the official image
`nocobase/nocobase`, at the current release, with PostgreSQL from its official image, as services of the project), a
tool that runs the site's own CLI, the default accounts in their roles, a collection with its records and a test page
made through the site's own API, the [NocoBase step pack](https://github.com/webship/nocobase-steps) wired into the
workspace's testing setup, and its AI items (two agents, a skill, a command and two prompts), each listed in the
workspace folder of its kind.

The workspace is container-based (DDEV by default): an NocoBase site is a row like any other, so the row menus the
core draws (start, stop, launch, clone, remove, tests) work on it unchanged. The plugin claims its sites with a file
of its own (`.ddev/config.nocobase.yaml`), so the Tests menu of the row offers the plugin's test users (see
[The default accounts](#the-default-accounts)).

It is made from the reference platform plugin, `@webship.co/workspace-wordpress`, and runs its site the way the
workspace's other image-based plugins run theirs: a generic project with the platform's official image as a service, behind the
project's web server.

## Install

```bash
cd ~/workspace
bash core/scripts/plugins.sh --require @webship.co/workspace-nocobase --with-needs   # npm install into the dashboard
bash core/scripts/plugins.sh --activate nocobase --with-needs                        # plugins.nocobase in settings.yml
bash core/scripts/plugins.sh --install nocobase                                      # commands, functions, args, AI items
bash core/scripts/plugins.sh --configure nocobase                                    # nothing to configure: it has no settings file
```

Or the same steps with the core's command line, from the workspace: `webship-workspace plugin require nocobase --with-needs`, then `plugin activate`, `plugin install` (and `plugin configure`) with the same name.

The same four steps are buttons on the dashboard's **Settings → Plugins** page. `--install` is idempotent.
`--uninstall` removes what it placed; an AI item you edited stays. `--remove nocobase` then takes the package out of
the dashboard.

Everything the plugin carries lands in the folder it belongs to, when that folder is an active workspace folder:

| What | Lands in |
| --- | --- |
| `cmd-nocobase-project.sh`, `cmd-tools-nocobase-cli.sh` | every active sites folder: `dev/`, `test/`, `sandboxes/`, `demos/` |
| The agents `nocobase-site-builder`, `nocobase-tester` | `ai-agents/` |
| The skill `nocobase-scenarios` | `ai-skills/` |
| The command `/nocobase-test` | `ai-commands/` |
| The prompts `nocobase-build-and-test`, `nocobase-scenarios-for-an-area` | `ai-prompts/` |

There they are listed like any other item of the folder, and installed into Claude Code from there.

## What it needs

A workspace starts empty, so the manifest says what else this plugin needs (`needs`):

- one sites folder, for the builder and the tool: `dev`, `test`, `sandboxes`, `demos` (`dev` is the one added when none is there). The folder also carries `cmd-tools-testing.sh` and the Users tools this plugin's hooks answer to.
- `ai-agents`, `ai-skills`, `ai-commands` and `ai-prompts`: the AI folders its agents, its skill, its command and its prompts are placed in.

`--require` says so, `--activate` and `--install` stop until the workspace has them, and `--with-needs` adds what is missing first:

```bash
bash core/scripts/plugins.sh --activate nocobase --with-needs   # dev and the four AI folders are required, activated and installed first
bash core/scripts/plugins.sh --install nocobase
```

Everything the builder runs for a site runs in containers, through the container tool the workspace already needs:
the site, its databases and the script that talks to its API are the containers'. The plugin asks for no command of
its own on the machine. Its sites run on DDEV, the workspace's default runtime; the builder does not offer the other
runtimes of the workspace yet.

The machine needs room: the official images are about 0.9 GB (the site) and 0.5 GB (PostgreSQL) on disk, and a site
uses about 600 MB of memory (its container is capped at 1.5 GB, its database's at 512 MB). Start a site only with at
least its peak plus 2 GB of memory free.

## What the package holds

| Path | What it is |
| --- | --- |
| `commands/cmd-nocobase-project.sh` | The builder, in the Build list as **NocoBase (the Community Edition, with its test page)**, installed into every sites folder |
| `commands/cmd-tools-nocobase-cli.sh` | The site's own CLI and the run of a site: what the site is, a CLI command, a restart, its log, what it holds, a tidy-up, the default accounts |
| `scripts/functions/fun-nocobase.sh` | The bash functions behind both, sourced by bootstrap once installed; the names the core's tools look for (`set_nocobase_users`, `add_nocobase_users`, `cancel_nocobase_users`, `testing_configure_nocobase`) |
| `scripts/args/arg-nocobase.sh`, `arg-nocobase-cli.sh` | Their argparse; the Build form draws the builder's flags from the first |
| `scripts/app/nocobase-site.py` | The step pack's site script: the accounts, the collection Orders with its records, the menu item of the page Orders, the counts and the tidy of a site through its own API, run in the web container, the password on its standard input |
| `scripts/app/orders-page.sql` | The blocks of the test page "Orders" (the step pack's own), as the site's UI editor stored them, restored into the site's database |
| `testing/site.feature` | The first feature a site gets when testing is set up |
| `ai/agents/nocobase-site-builder.md` | The agent that builds and maintains sites with these commands |
| `ai/agents/nocobase-tester.md` | The agent that writes and runs scenarios with the NocoBase step pack |
| `ai/skills/nocobase-scenarios/` | The skill: the step pack's phrases by area, the traps found on a real site, three example features |
| `ai/commands/nocobase-test.md` | The slash command `/nocobase-test <site>`: set up, match every step, run, report |
| `ai/prompts/nocobase-build-and-test.md`, `nocobase-scenarios-for-an-area.md` | Two prompts: whole launch commands for a new session |
| `src/index.ts` | `register(api)`: what the assistant is told about NocoBase here |
| `features/nocobase.feature` | Scenarios for the dashboard's own browser suite |

The `workspacePlugin` block in `package.json` is the manifest the installer reads.

## What is different from a PHP platform

A NocoBase site is a Node.js server with its own database, and DDEV has no project type for it. The plugin keeps the
shape of the reference and changes only this:

| | WordPress (the reference) | NocoBase |
| --- | --- | --- |
| Project | `--project-type=wordpress`, nginx and PHP | `--project-type=generic --webserver-type=nginx-fpm --docroot=public --omit-containers=db`: the web server passes every request on to the site's service (`.ddev/nginx_full/nginx-site.conf`), with the upgrade its live connection needs; no database container of the container tool's own |
| Recognised by | The DDEV project type | The file `.ddev/config.nocobase.yaml`: where the site's service answers, its release, its address, whether it was installed, and the plugin's claim on the project |
| The site | PHP of the web image | The official image `nocobase/nocobase:<release>` as the service `nocobase` (`.ddev/docker-compose.nocobase.yaml`), capped at 1.5 GB, with a key of its own made for each build |
| Getting the code | `wp core download` | The image: nothing is built |
| Install | `wp core install` | The site installs itself on its first start; `--install` gives it the first account `administrator` |
| Database | The container tool's | `postgres:16` as the service `nocobase-db`, capped at 512 MB, in a volume of the project |
| Accounts | WP-CLI | The site's own API, by a script in the web container, the password on its standard input |
| Test data | WP-CLI | The collection and its records through the site's API; the page's menu item through the API, its blocks restored into the database as the UI editor stored them |
| Removing it | `ddev delete` | The same, and the volumes go with the project |
| Tests menu of the row | Reads the project type | The plugin's claim: the core offers the plugin's test users (`nocobase`) |

No public domain, no hosted service, no licence key, no commercial plugin and no account anywhere: the site answers at
`https://<name>.ddev.site` through the container tool's router. NocoBase's Community Edition is under the Apache-2.0
licence with the supplementary terms of its own licence agreement; the plugin only runs its official image.

## Users and roles

The accounts the plugin makes on a site, the ones a scenario signs in as, each with a real role of NocoBase (the build makes them with the site's own API).

| User | Role in NocoBase | What they can do |
| --- | --- | --- |
| `administrator` | Root (with Admin and Member) | Everything; switches between its roles |
| `manager` | Admin | Configures the interface, the data and the plugins; adds, edits and deletes records |
| `member` | Member | Views the records; no settings, no UI editor |

Roles as NocoBase documents them: https://docs.nocobase.com/handbook/acl

## The commands

Run them from a sites folder. `--help` is safe on both.

### Build a site

```bash
cd ~/workspace/dev
bash cmd-nocobase-project.sh nocobasesite --install --add-users                              # the current release, 2.2.62
bash cmd-nocobase-project.sh nocobasesite --nocobase-version 2.2.62 --install --add-users    # a release of the official image
bash cmd-nocobase-project.sh nocobasebare                                                    # the site as it comes
```

| Flag | What it does |
| --- | --- |
| `--install` | The site's first account, `administrator` (`administrator@example.com`, the Root role), set when the site installs itself. Without it the site installs itself with the image's own first account |
| `--add-users` | With `--install`: the accounts manager (Admin) and member (Member), the collection Orders with five records, and the page Orders of the menu |
| `--nocobase-version <X.Y.Z>` | The release tag of the official image, `2.2.62` (the current one) by default |
| `--launch` | Open the site when it is ready |

The site answers at `https://nocobasesite.ddev.site`. A project of the same name is deleted first, with its volumes.

A build takes about two minutes once the images are on the machine (pulling them the first time takes longer); the
site then uses about 600 MB of memory. Check the free memory and disk first (`free -g`, `df -h /`), and build one site
at a time on a machine others use.

### Work on a site

```bash
bash cmd-tools-nocobase-cli.sh nocobasesite                              # release, address, accounts
bash cmd-tools-nocobase-cli.sh nocobasesite --nocobase-cli "pm list"     # a command of the site's own CLI in its container
bash cmd-tools-nocobase-cli.sh nocobasesite --nocobase-cli="--help"      # options alone: joined to the flag with =
bash cmd-tools-nocobase-cli.sh nocobasesite --restart                    # restart the project and wait for the site
bash cmd-tools-nocobase-cli.sh nocobasesite --logs                       # the end of the site's log
bash cmd-tools-nocobase-cli.sh nocobasesite --counts                     # what the site holds: users, roles, collections, records, pages
bash cmd-tools-nocobase-cli.sh nocobasesite --tidy                       # remove what a stopped test run left
bash cmd-tools-nocobase-cli.sh nocobasesite --add-users                  # the default accounts, the collection and the page Orders
bash cmd-tools-nocobase-cli.sh nocobasesite --cancel-users               # delete manager and member
```

The site's CLI (`yarn nocobase`) runs in the site's container (`pm list`, `db:sync`, ...). A value of `--nocobase-cli`
that starts with a dash (options alone, as `--help`) is joined to the flag with `=`, or the tool takes it for an
option of its own.

### The default accounts

| Account | Address | Role | Handle in the tests |
| --- | --- | --- | --- |
| `administrator` | `administrator@example.com` | Root (the first account), with Admin and Member | `administrator` |
| `manager` | `manager@example.com` | Admin: configures the interface, the data and the plugins | `manager` |
| `member` | `member@example.com` | Member: views every record, changes none | `member` |

Each account has the password of the workspace's other default lists and signs in with its username or its email
address. They are made through the site's own API, by the site script run in the web container (the password on its
standard input: never on a command line or in a file), which puts an account's roles and password back when it is
there already. With them come the Member role's view of every record, the collection Orders with five records, and
the page Orders of the menu (a table with its add, view, edit and delete popups).

**Cancel** deletes manager and member through the site's API; the first account stays. They are for local sites and
for tests.

The row's Tests menu offers **Add the test users** and **Cancel the test users** for a site this plugin claims: they
run the same list as

```bash
bash cmd-tools-add-users.sh nocobasesite nocobase       # the core's tool, with the plugin's list
bash cmd-tools-cancel-users.sh nocobasesite nocobase
```

A site built without `--install` has not the workspace's first account: the tools say so and change nothing.

### Test a site

```bash
bash cmd-tools-testing.sh nocobasesite                  # webship-js, the step pack, the users registry, a first feature
bash cmd-tools-testing.sh nocobasesite --run            # run the suite in the container
bash cmd-tools-testing.sh nocobasesite --run --path tests/features/site.feature
```

`cmd-tools-testing.sh` is the workspace's own. For a NocoBase site it also adds `@webship-js/nocobase-steps` to
`package.json`, lists its step definitions in `cucumber.js` after webship-js's own, writes the manager account that
removes what a scenario made, the browser messages that are not the app's fault (a visitor's 401, a refused form's
400 or 401, a form refused in the browser), the users registry (the handles above, overridable with
`CMS_<HANDLE>_USERNAME`, `_EMAIL` and `_PASSWORD`), the tags that keep the pack's assertions that must fail out of a
normal run, and the site's address in place of the starter's `http://localhost:8080`. It places
`tests/features/site.feature` when the project has none, and makes sure the default accounts, the collection and the
page Orders are in a site with its first account once it answers again (installing the webship-js add-on restarts
the project, and the site with it). Run it again and it adds what is missing and keeps what you changed.

A scenario of your own reads like this one, from the step pack's phrases (the skill `nocobase-scenarios` lists them
by area):

```gherkin
Feature: The orders
  Scenario: A manager reads an order's details
    Given I am a logged in user with the "manager" user
    When I go to the page "Orders"
    And I press "View" on the row with "Beta Foods"
    Then the popup should show "Status : Paid"
```

`tests/features/site.feature` and the features of the step pack pass on a site built with `--install --add-users`.

## The AI items

`ai/` in the package holds one folder per kind, the manifest's `ai` block names each item, and `--install` places
it in the workspace folder of that kind.

| Kind | Item | Use it to |
| --- | --- | --- |
| Agent | `nocobase-site-builder` | Build, maintain or remove a site with the commands above, in containers only |
| Agent | `nocobase-tester` | Set the testing stack up, look at the pages in the Playwright MCP browser first, write scenarios from the pack's steps and run them; it never creates an account in a suite and never writes a platform name into a step phrase |
| Skill | `nocobase-scenarios` | Write a scenario from phrases that exist: the pack's steps by area, the handles of the users registry, the traps found on a real site, and three features that pass on a site with the default accounts and the test page |
| Command | `/nocobase-test <site> [feature or @tag]` | Run the suite of a site from inside a session: set up when missing, match every step, run, report what failed and why |
| Prompt | `nocobase-build-and-test` | Start a session that builds a site, says what it is, sets the testing stack up and runs the first feature |
| Prompt | `nocobase-scenarios-for-an-area` | Start a session that writes and runs the scenarios of one area of a site |

After `--install` each is in its folder on the dashboard. **Install** there puts an agent, a skill or a command
into Claude Code (`~/.claude/agents`, `~/.claude/skills`, `~/.claude/commands`), or from the command line:

```bash
cd ~/workspace/ai-agents   && bash cmd-tools-ai-items.sh nocobase-tester --install
cd ~/workspace/ai-skills   && bash cmd-tools-ai-items.sh nocobase-scenarios --install
cd ~/workspace/ai-commands && bash cmd-tools-ai-items.sh nocobase-test --install
```

A prompt is not installed: it is the whole `claude …` launch command of a new session, and the dashboard's
**New screen** form lists it as a template. By hand, fill the placeholders in and run the command of the file from
the folder it names.

The items are written for any AI CLI, with Claude Code as the default shape: the frontmatter and the file layout
are Claude Code's, the body of each item is plain Markdown that names no tool or feature of one CLI, a command says
in words what its arguments are, and the text between the triple quotes of a prompt can be given to another AI CLI
as it is.

Every step phrase the items show is checked against the definitions of the step pack and of webship-js
(`tests/fixtures/step-definitions.txt`), and every command and flag against the plugin's own.

## Develop it

```bash
npm install     # builds dist/ (TypeScript)
npm run lint
npm test        # the manifest, the commands, the AI items, the functions against a scaffolded project
```

CI runs the same on Node.js 24 and 26, parses every shell script, and runs the plugin's `features/nocobase.feature`
against a dashboard with this plugin installed (`webship/workspace/.github/workflows/plugin-browser-suite.yml`).

## Languages

The strings this plugin draws are in `i18n/en.json`, written from the sources by the core's extractor, and translated in `i18n/ar.json`, which the manifest's `translations` ships. On a dashboard drawn in Arabic the plugin's menus, pages and settings labels are in Arabic; an older dashboard shows the English text.

After changing a text a person reads, run `WORKSPACE_APP=<core>/core/workspace-app npm run i18n` and add its translation to each catalog: `npm test` fails on a string that is not in the catalogs.

## Sponsor

Webship-js, its step packs, Webship Workspace and its plugins are free and open source. If they help your team, please [sponsor Webship](https://webship.co/sponsor). Sponsorship keeps them working with every new release of the platforms they test.
