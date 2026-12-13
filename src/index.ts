/**
 * Budibase for Webship Workspace: a platform plugin.
 *
 * What the package carries is placed by the installer from the manifest: the builder and the CLI tool in
 * the sites folders, their functions and argparse under core/scripts/plugins/budibase/ (with the site script that talks
 * to a site's own API and makes its test app, and the first feature of a site), and its AI items (ai/ in this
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
 * The plugin's name. A Budibase site is a generic DDEV project: the plugin claims it with .ddev/config.budibase.yaml,
 * and the core's tools call its functions under budibase.
 */
export const PLATFORM = 'budibase';

/** The commands the installer places in every sites folder. */
export const COMMANDS = ['cmd-budibase-project.sh', 'cmd-tools-budibase-cli.sh'];

/** The agents the installer places in the AI Agents folder. */
export const AGENTS = ['budibase-site-builder', 'budibase-tester'];

/** The skill the installer places in the AI Skills folder (a folder each, with its SKILL.md). */
export const SKILLS = ['budibase-scenarios'];

/** The slash command the installer places in the AI Commands folder. */
export const AI_COMMANDS = ['budibase-test'];

/** The prompts the installer places in the AI Prompts folder: each a whole launch command for a new session. */
export const PROMPTS = ['budibase-build-and-test', 'budibase-scenarios-for-an-area'];

/** What the assistant is told about Budibase in this workspace. */
export function assistantContext(): string {
  return [
    'Budibase (a plugin, @webship.co/workspace-budibase): a site is built with',
    '`bash cmd-budibase-project.sh <name> --install --add-users` from a sites folder (dev, test, sandboxes, demos):',
    'the low-code platform\'s free self-hosted release from the official single image budibase/budibase (v4.5.0 by default, with `--budibase-version`),',
    'as a service of a generic DDEV project capped at 3 GB (it peaks at about 2.8 GB; the image is about 3.6 GB on disk), with its data in a volume of the project, at https://<name>.ddev.site;',
    '`--install` makes its first account administrator@example.com (an Admin);',
    '`--add-users` makes the accounts creator (a Creator) and appuser (an App user), each @example.com,',
    'and the workspace Webship Orders with its table and its test app Orders (a form, a picker, a table, a dialog, three pages), published at /app/webship-orders/orders.',
    '`bash cmd-tools-budibase-cli.sh <name>` says what the site is; `--exec "<command>"` runs a command in the site\'s container,',
    '`--restart` restarts it, `--logs` shows its log, `--counts` says what it holds, `--tidy` removes what a stopped test run left,',
    '`--add-users` and `--cancel-users` manage the default accounts.',
    '`bash cmd-tools-testing.sh <name>` sets up webship-js with the Budibase step pack; `--run` runs the suite.',
    `For Budibase work, hand over to the agents ${AGENTS.map((a) => `\`${a}\``).join(' and ')}.`,
    `The plugin also places the skill ${SKILLS.map((a) => `\`${a}\``).join(', ')} (the step pack's phrases, by area) in ai-skills/,`,
    `the command ${AI_COMMANDS.map((a) => `\`/${a} <site>\``).join(', ')} in ai-commands/ and the prompts ${PROMPTS.map((a) => `\`${a}\``).join(' and ')} in ai-prompts/.`,
    'The free plan holds one workspace. Never use a paid plan, a licence key or a cloud account, and never sign in to any vendor service.',
  ].join(' ');
}

export function register(api: PluginApi): void {
  api.addAssistantContext(assistantContext);
}
