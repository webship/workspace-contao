/**
 * Contao for Webship Workspace: a platform plugin.
 *
 * What the package carries is placed by the installer from the manifest: the builder and the
 * console tool in the sites folders, their functions, argparse, the site's data script and the first
 * feature under core/scripts/plugins/contao/, and its AI items (ai/ in this package) in the folder
 * of their kind: the agents in AI Agents, the skill in AI Skills, the command in AI Commands, the
 * prompts in AI Prompts. The dashboard needs nothing drawn for it: the builder is in the Build list
 * because it is a cmd-*-project.sh, the row menus are the core's, the AI items are listed like any
 * other. What register() adds is what the assistant is told.
 *
 * Everything the dashboard is asked for goes through `api`; this package requires nothing from the
 * dashboard's own files, so it can be installed from npm and removed without a trace.
 */

import type { PluginApi } from '@webship.co/workspace-plugin-api';

/** The plugin's name. A Contao project is a DDEV project of type php that the builder claims (.ddev/config.contao.yaml). */
export const PLATFORM = 'contao';

/** The commands the installer places in every sites folder. */
export const COMMANDS = ['cmd-contao-project.sh', 'cmd-tools-contao-cli.sh'];

/** The agents the installer places in the AI Agents folder. */
export const AGENTS = ['contao-site-builder', 'contao-tester'];

/** The skill the installer places in the AI Skills folder (a folder each, with its SKILL.md). */
export const SKILLS = ['contao-scenarios'];

/** The slash command the installer places in the AI Commands folder. */
export const AI_COMMANDS = ['contao-test'];

/** The prompts the installer places in the AI Prompts folder: each a whole launch command for a new session. */
export const PROMPTS = ['contao-build-and-test', 'contao-scenarios-for-a-screen'];

/** What the assistant is told about Contao in this workspace. */
export function assistantContext(): string {
  return [
    'Contao (a plugin, @webship.co/workspace-contao): a Contao site is built with',
    '`bash cmd-contao-project.sh <name> --install --add-users --test-content` from a sites folder (dev, test, sandboxes, demos),',
    'from the Managed Edition (5.7, the long-term support line, by default; `--version 6.0` for the current line),',
    'in a container like every other project (DDEV project type php, docroot public), at https://<name>.ddev.site, the back end at /contao;',
    '`--install` sets up the database with the site\'s own migrations and makes the workspace account its first administrator,',
    '`--test-content` adds the step pack\'s test content (a page tree, articles, 12 news, 4 events, a contact form, a member login and a protected page),',
    '`--add-users` the default accounts (administrator and editor in the back end, member on the front end).',
    '`bash cmd-tools-contao-cli.sh <name>` says what the site is and lists its accounts; `--run "<command>"` runs the site\'s console in it,',
    '`--update` updates its packages and migrates, `--add-users` and `--cancel-users` add or delete the default accounts.',
    '`bash cmd-tools-testing.sh <name>` sets up webship-js with the Contao step pack; `--run` runs the suite.',
    `For Contao work, hand over to the agents ${AGENTS.map((a) => `\`${a}\``).join(' and ')}.`,
    `The plugin also places the skill ${SKILLS.map((a) => `\`${a}\``).join(', ')} (the step pack's phrases, by area) in ai-skills/,`,
    `the command ${AI_COMMANDS.map((a) => `\`/${a} <site>\``).join(', ')} in ai-commands/ and the prompts ${PROMPTS.map((a) => `\`${a}\``).join(' and ')} in ai-prompts/.`,
    'Never run php, composer or the site\'s console on the host for a project; the container holds the database (.env.local names it).',
  ].join(' ');
}

export function register(api: PluginApi): void {
  api.addAssistantContext(assistantContext);
}
