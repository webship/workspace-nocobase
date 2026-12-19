/**
 * NocoBase for Webship Workspace: a platform plugin.
 *
 * What the package carries is placed by the installer from the manifest: the builder and the CLI tool in the sites
 * folders, their functions and argparse under core/scripts/plugins/nocobase/ (with the site script that talks to a
 * site's own API, the blocks of the test page it restores, and the first feature of a site), and its AI items (ai/ in this
 * package) in the folder of their kind: the agents in AI Agents, the skill in AI Skills, the command in AI Commands, the
 * prompts in AI Prompts. The dashboard needs nothing drawn for it: the builder is in the Build list because it is a
 * cmd-*-project.sh, the row menus are the core's, the AI items are listed like any other. What register() adds is what
 * the assistant is told.
 *
 * Everything the dashboard is asked for goes through `api`; this package requires nothing from the dashboard's own
 * files, so it can be installed from npm and removed without a trace.
 */

import type { PluginApi } from '@webship.co/workspace-plugin-api';

/**
 * The plugin's name. A NocoBase site is a generic DDEV project: the plugin claims it with .ddev/config.nocobase.yaml,
 * and the core's tools call its functions under nocobase.
 */
export const PLATFORM = 'nocobase';

/** The commands the installer places in every sites folder. */
export const COMMANDS = ['cmd-nocobase-project.sh', 'cmd-tools-nocobase-cli.sh'];

/** The agents the installer places in the AI Agents folder. */
export const AGENTS = ['nocobase-site-builder', 'nocobase-tester'];

/** The skill the installer places in the AI Skills folder (a folder each, with its SKILL.md). */
export const SKILLS = ['nocobase-scenarios'];

/** The slash command the installer places in the AI Commands folder. */
export const AI_COMMANDS = ['nocobase-test'];

/** The prompts the installer places in the AI Prompts folder: each a whole launch command for a new session. */
export const PROMPTS = ['nocobase-build-and-test', 'nocobase-scenarios-for-an-area'];

/** What the assistant is told about NocoBase in this workspace. */
export function assistantContext(): string {
  return [
    'NocoBase (a plugin, @webship.co/workspace-nocobase): a site is built with',
    '`bash cmd-nocobase-project.sh <name> --install --add-users` from a sites folder (dev, test, sandboxes, demos):',
    'the low-code app builder\'s Community Edition from the official image nocobase/nocobase (2.2.62 by default, with `--nocobase-version`),',
    'with PostgreSQL 16, as services of a generic DDEV project (the site capped at 1.5 GB, it uses about 600 MB; its database at 512 MB), at https://<name>.ddev.site;',
    '`--install` makes its first account administrator (the Root role, with Admin and Member too);',
    '`--add-users` adds the accounts manager (Admin) and member (Member, who views the records and changes none), each @example.com,',
    'the collection Orders with five records and the page Orders of the menu (a table with its add, view, edit and delete popups).',
    '`bash cmd-tools-nocobase-cli.sh <name>` says what the site is; `--nocobase-cli "<command>"` runs the site\'s own CLI in its container (pm list, db:sync),',
    '`--restart` restarts it, `--logs` shows its log, `--counts` says what it holds, `--tidy` removes what a stopped test run left,',
    '`--add-users` and `--cancel-users` manage the default accounts.',
    '`bash cmd-tools-testing.sh <name>` sets up webship-js with the NocoBase step pack; `--run` runs the suite.',
    `For NocoBase work, hand over to the agents ${AGENTS.map((a) => `\`${a}\``).join(' and ')}.`,
    `The plugin also places the skill ${SKILLS.map((a) => `\`${a}\``).join(', ')} (the step pack's phrases, by area) in ai-skills/,`,
    `the command ${AI_COMMANDS.map((a) => `\`/${a} <site>\``).join(', ')} in ai-commands/ and the prompts ${PROMPTS.map((a) => `\`${a}\``).join(' and ')} in ai-prompts/.`,
    'Only the free Community Edition: never a licence key, a commercial plugin, or a sign-in to any vendor service.',
  ].join(' ');
}

export function register(api: PluginApi): void {
  api.addAssistantContext(assistantContext);
}
