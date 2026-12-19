# @webship.co/workspace-budibase

<!-- links:start -->
**Links:** [npm](https://www.npmjs.com/package/@webship.co/workspace-budibase) · [GitHub](https://github.com/webship/workspace-budibase) · [Issues](https://github.com/webship/workspace-budibase/issues) · [Changelog](https://github.com/webship/workspace-budibase/blob/1.0.x/CHANGELOG.md) · [Docs](https://webship.co/docs/webship-workspace/1.0.x/plugins/budibase) · [Webship Workspace](https://webship.co/docs/webship-workspace/1.0.x)
<!-- links:end -->

Budibase for the [Webship Workspace](https://github.com/webship/workspace) dashboard: a builder that makes a real site
of the open-source low-code platform in containers (its free self-hosted release from the official single image
`budibase/budibase`, at the current release, as a service of the project, with its data in a volume of the project),
a tool that runs commands in the site's container, the default accounts in their roles and a test workspace and app
made through the site's own API, the
[Budibase step pack](https://github.com/webship/budibase-steps) wired into the workspace's testing setup, and its AI
items (two agents, a skill, a command and two prompts), each listed in the workspace folder of its kind.

The workspace is container-based (DDEV by default): a Budibase site is a row like any other, so the row menus the
core draws (start, stop, launch, clone, remove, tests) work on it unchanged. The plugin claims its sites with a file
of its own (`.ddev/config.budibase.yaml`), so the Tests menu of the row offers the plugin's test users (see
[The default accounts](#the-default-accounts)).

It is made from the reference platform plugin, `@webship.co/workspace-wordpress`, and runs its site the way the
Keycloak plugin runs its server: a generic project with the platform's official image as a service, behind the
project's web server; the image bundles its own databases, so the project has none.

## Install

```bash
cd ~/workspace
bash core/scripts/plugins.sh --require @webship.co/workspace-budibase --with-needs   # npm install into the dashboard
bash core/scripts/plugins.sh --activate budibase --with-needs                        # plugins.budibase in settings.yml
bash core/scripts/plugins.sh --install budibase                                      # commands, functions, args, AI items
bash core/scripts/plugins.sh --configure budibase                                    # nothing to configure: it has no settings file
```

The same four steps are buttons on the dashboard's **Settings → Plugins** page. `--install` is idempotent.
`--uninstall` removes what it placed; an AI item you edited stays. `--remove budibase` then takes the package out of
the dashboard.

Everything the plugin carries lands in the folder it belongs to, when that folder is an active workspace folder:

| What | Lands in |
| --- | --- |
| `cmd-budibase-project.sh`, `cmd-tools-budibase-cli.sh` | every active sites folder: `dev/`, `test/`, `sandboxes/`, `demos/` |
| The agents `budibase-site-builder`, `budibase-tester` | `ai-agents/` |
| The skill `budibase-scenarios` | `ai-skills/` |
| The command `/budibase-test` | `ai-commands/` |
| The prompts `budibase-build-and-test`, `budibase-scenarios-for-an-area` | `ai-prompts/` |

There they are listed like any other item of the folder, and installed into Claude Code from there.

## What it needs

A workspace starts empty, so the manifest says what else this plugin needs (`needs`):

- one sites folder, for the builder and the tool: `dev`, `test`, `sandboxes`, `demos` (`dev` is the one added when none is there). The folder also carries `cmd-tools-testing.sh` and the Users tools this plugin's hooks answer to.
- `ai-agents`, `ai-skills`, `ai-commands` and `ai-prompts`: the AI folders its agents, its skill, its command and its prompts are placed in.

`--require` says so, `--activate` and `--install` stop until the workspace has them, and `--with-needs` adds what is missing first:

```bash
bash core/scripts/plugins.sh --activate budibase --with-needs   # dev and the four AI folders are required, activated and installed first
bash core/scripts/plugins.sh --install budibase
```

Everything the builder runs for a site runs in containers, through the container tool the workspace already needs:
the site, its databases and the script that talks to its API are the containers'. The plugin asks for no command of
its own on the machine. Its sites run on DDEV, the workspace's default runtime; the builder does not offer the other
runtimes of the workspace yet.

The machine needs room: the official image is about 3.6 GB on disk, and a site peaks at about 2.8 GB of memory (its
container is capped at 3 GB). Start a site only with at least its peak plus 2 GB of memory free.

## What the package holds

| Path | What it is |
| --- | --- |
| `commands/cmd-budibase-project.sh` | The builder, in the Build list as **Budibase (the free self-hosted release, with its test app)**, installed into every sites folder |
| `commands/cmd-tools-budibase-cli.sh` | The run of a site: what the site is, a command in its container, a restart, its log, what it holds, a tidy-up, the default accounts |
| `scripts/functions/fun-budibase.sh` | The bash functions behind both, sourced by bootstrap once installed; the names the core's tools look for (`set_budibase_users`, `add_budibase_users`, `cancel_budibase_users`, `testing_configure_budibase`) |
| `scripts/args/arg-budibase.sh`, `arg-budibase-cli.sh` | Their argparse; the Build form draws the builder's flags from the first |
| `scripts/app/budibase-site.py` | The step pack's site script: the first account, the accounts, the workspace Webship Orders with its table and its test app Orders (made and published), the counts and the tidy of a site through its own API, run in the web container, the password on its standard input |
| `testing/site.feature` | The first feature a site gets when testing is set up |
| `ai/agents/budibase-site-builder.md` | The agent that builds and maintains sites with these commands |
| `ai/agents/budibase-tester.md` | The agent that writes and runs scenarios with the Budibase step pack |
| `ai/skills/budibase-scenarios/` | The skill: the step pack's phrases by area, the traps found on a real site, three example features |
| `ai/commands/budibase-test.md` | The slash command `/budibase-test <site>`: set up, match every step, run, report |
| `ai/prompts/budibase-build-and-test.md`, `budibase-scenarios-for-an-area.md` | Two prompts: whole launch commands for a new session |
| `src/index.ts` | `register(api)`: what the assistant is told about Budibase here |
| `features/budibase.feature` | Scenarios for the dashboard's own browser suite |

The `workspacePlugin` block in `package.json` is the manifest the installer reads.

## What is different from a PHP platform

A Budibase site is a set of Node.js services with a document database, a cache and an object store, all in its
official single image, and DDEV has no project type for it. The plugin keeps the shape of the reference and changes only this:

| | WordPress (the reference) | Budibase |
| --- | --- | --- |
| Project | `--project-type=wordpress`, nginx and PHP | `--project-type=generic --webserver-type=nginx-fpm --docroot=public --omit-containers=db`: the web server passes every request on to the site's service (`.ddev/nginx_full/nginx-site.conf`), with the upgrade its live connections need |
| Recognised by | The DDEV project type | The file `.ddev/config.budibase.yaml`: where the site's service answers, its release, its address, whether it was installed, and the plugin's claim on the project |
| The site | PHP of the web image | The official image `budibase/budibase:<release>` as the service `budibase` (`.ddev/docker-compose.budibase.yaml`), capped at 3 GB, its data in a volume of the project, its AI gateway left off and its limit of sign-ins per address raised for tests; its keys made once per build in `.ddev/budibase.env`, readable by its owner only |
| Getting the code | `wp core download` | The image: nothing is built |
| Install | `wp core install` | `--install`: the first account through the site's own API |
| Database | The container tool's | The image's own (a document database), in a volume of the project |
| Accounts | WP-CLI | The site's users API, by a script in the web container (the password on its standard input) |
| Removing it | `ddev delete` | The same, and the volume goes with the project |
| Tests menu of the row | Reads the project type | The plugin's claim: the core offers the plugin's test users (`budibase`) |

No public domain, no hosted service, no paid plan, licence key or trial, and no account anywhere: the site answers
at `https://<name>.ddev.site` through the container tool's router.

## Users and roles

The accounts the plugin makes on a site, the ones a scenario signs in as, each with its role in Budibase.

| User | Role in Budibase | What they can do |
| --- | --- | --- |
| `administrator` | Admin (the first account) | Everything: the workspaces, the users, the settings |
| `creator` | Creator of the workspace Webship Orders | Builds, sets live and publishes its apps |
| `appuser` | App user (the Basic role of the apps) | Uses the published apps |

The accounts sign in by email; the addresses, the password, the test app that comes with them and how to add or remove them are under [The default accounts](#the-default-accounts).

## The commands

Run them from a sites folder. `--help` is safe on both.

### Build a site

```bash
cd ~/workspace/dev
bash cmd-budibase-project.sh budibasesite --install --add-users                              # the current release, v4.5.0
bash cmd-budibase-project.sh budibasesite --budibase-version v4.5.0 --install --add-users    # a release of the official image
bash cmd-budibase-project.sh budibasebare                                                    # the site as it comes
```

| Flag | What it does |
| --- | --- |
| `--install` | The site's first account, `administrator@example.com`, an Admin, made through its own API. Without it the site comes as it is, and the browser shows its setup page |
| `--add-users` | With `--install`: the accounts creator and appuser in their roles, and the workspace Webship Orders with its test app Orders, published at `/app/webship-orders/orders` |
| `--budibase-version <vX.Y.Z>` | The release tag of the official image, `v4.5.0` (the current one) by default |
| `--launch` | Open the site when it is ready |

The site answers at `https://budibasesite.ddev.site`. A project of the same name is deleted first, with its data.

A build takes about three minutes once the image is on the machine (pulling it the first time takes longer); the site
then uses about 2.4 GB of memory. Check the free memory and disk first (`free -g`, `df -h /`), and build one site at a
time on a machine others use.

### Work on a site

```bash
bash cmd-tools-budibase-cli.sh budibasesite                                    # release, address, accounts
bash cmd-tools-budibase-cli.sh budibasesite --exec "pm2 list"                  # a command in the site's container (/app)
bash cmd-tools-budibase-cli.sh budibasesite --exec "node --version"           # the Node.js of the site's services
bash cmd-tools-budibase-cli.sh budibasesite --restart                          # restart the project and wait for the site
bash cmd-tools-budibase-cli.sh budibasesite --logs                             # the end of the site's log
bash cmd-tools-budibase-cli.sh budibasesite --counts                           # what the site holds: workspaces, users, apps, rows
bash cmd-tools-budibase-cli.sh budibasesite --tidy                             # remove what a stopped test run left
bash cmd-tools-budibase-cli.sh budibasesite --add-users                        # the default accounts and the test workspace
bash cmd-tools-budibase-cli.sh budibasesite --cancel-users                     # remove creator and appuser
```

`--exec` runs in the site's container, in its app folder (`/app`): its process manager (`pm2`) and any command of the
image. Quote the whole command.

### The default accounts

| Account | Address | Role | Handle in the tests |
| --- | --- | --- | --- |
| `administrator` | `administrator@example.com` | the first account, an Admin | `administrator` |
| `creator` | `creator@example.com` | a Creator of Webship Orders: builds, sets live and publishes its apps | `creator` |
| `appuser` | `appuser@example.com` | an App user: the Basic role of the apps of Webship Orders | `appuser` |

Each account has the password of the workspace's other default lists and signs in with its email address. They are
made through the site's own API, by the site script run in the web container (the password on its standard input:
never on a command line or in a file). An account that is there already gets its role and password back. With them
comes the workspace Webship Orders (the free plan holds one) with its table of orders and its test app Orders (a form,
a picker, a table, a dialog, a page for every user and one of the Admin role), published.

**Cancel** removes creator and appuser; the first account stays the Admin. They are for local sites and for tests.

The row's Tests menu offers **Add the test users** and **Cancel the test users** for a site this plugin claims: they
run the same list as

```bash
bash cmd-tools-add-users.sh budibasesite budibase       # the core's tool, with the plugin's list
bash cmd-tools-cancel-users.sh budibasesite budibase
```

A site built without `--install` has no first account, and so no place for the default accounts: the tools say so and
change nothing.

### Test a site

```bash
bash cmd-tools-testing.sh budibasesite                  # webship-js, the step pack, the users registry, a first feature
bash cmd-tools-testing.sh budibasesite --run            # run the suite in the container
bash cmd-tools-testing.sh budibasesite --run --path tests/features/site.feature
```

`cmd-tools-testing.sh` is the workspace's own. For a Budibase site it also adds `@webship-js/budibase-steps` to
`package.json`, lists its step definitions in `cucumber.js` after webship-js's own, writes the manager account that
removes what a scenario made, the workspace of the test app, the browser messages that are not the app's fault (the
site's 403 answers to a visitor and to an App user, which the browser logs as failed loads), the users
registry (the handles above, by their email addresses, overridable with `CMS_<HANDLE>_EMAIL` and
`CMS_<HANDLE>_PASSWORD`), the tags that keep the pack's assertions that must fail out of a normal run, and the site's
address in place of the starter's `http://localhost:8080`. It places `tests/features/site.feature` when the project has
none, and makes sure the default accounts and the test app are in a site with its first account once it answers again
(installing the webship-js add-on restarts the project, and the site with it). Run it again and it adds what is
missing and keeps what you changed.

Until `@webship-js/budibase-steps` is on npm, give the testing setup its tarball (`npm pack` of the pack) with
`bash cmd-tools-testing.sh budibasesite --add-steps <path to the tarball>`, then run the setup again.

A scenario of your own reads like this one, from the step pack's phrases (the skill `budibase-scenarios` lists them
by area):

```gherkin
Feature: The orders app
  Scenario: A user reads the orders and opens their details
    Given I am a logged in user with the "appuser" user
    And I am using the app "Orders"
    Then the app table should show a row with "Beta Foods"
    When I press the app button "Open details"
    Then the app should show the dialog "Order details"
```

`tests/features/site.feature` and the features of the step pack pass on a site built with `--install --add-users`.

## The AI items

`ai/` in the package holds one folder per kind, the manifest's `ai` block names each item, and `--install` places
it in the workspace folder of that kind.

| Kind | Item | Use it to |
| --- | --- | --- |
| Agent | `budibase-site-builder` | Build, maintain or remove a site with the commands above, in containers only |
| Agent | `budibase-tester` | Set the testing stack up, look at the pages in the Playwright MCP browser first, write scenarios from the pack's steps and run them; it never creates an account in a suite and never writes a platform name into a step phrase |
| Skill | `budibase-scenarios` | Write a scenario from phrases that exist: the pack's steps by area, the handles of the users registry, the traps found on a real site, and three features that pass on a site with the default accounts and the test app |
| Command | `/budibase-test <site> [feature or @tag]` | Run the suite of a site from inside a session: set up when missing, match every step, run, report what failed and why |
| Prompt | `budibase-build-and-test` | Start a session that builds a site, says what it is, sets the testing stack up and runs the first feature |
| Prompt | `budibase-scenarios-for-an-area` | Start a session that writes and runs the scenarios of one area of a site |

After `--install` each is in its folder on the dashboard. **Install** there puts an agent, a skill or a command
into Claude Code (`~/.claude/agents`, `~/.claude/skills`, `~/.claude/commands`), or from the command line:

```bash
cd ~/workspace/ai-agents   && bash cmd-tools-ai-items.sh budibase-tester --install
cd ~/workspace/ai-skills   && bash cmd-tools-ai-items.sh budibase-scenarios --install
cd ~/workspace/ai-commands && bash cmd-tools-ai-items.sh budibase-test --install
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

CI runs the same on Node.js 24 and 26, parses every shell script, and runs the plugin's `features/budibase.feature`
against a dashboard with this plugin installed (`webship/workspace/.github/workflows/plugin-browser-suite.yml`).

## Languages

The strings this plugin draws are in `i18n/en.json`, written from the sources by the core's extractor, and translated in `i18n/ar.json` and `i18n/fr.json`, which the manifest's `translations` ships. On a dashboard drawn in Arabic or French the plugin's menus, pages and settings labels are in that language; an older dashboard shows the English text.

After changing a text a person reads, run `WORKSPACE_APP=<core>/core/workspace-app npm run i18n` and add its translation to each catalog: `npm test` fails on a string that is not in the catalogs.

## Sponsor

Webship-js, its step packs, Webship Workspace and its plugins are free and open source. If they help your team, please [sponsor Webship](https://webship.co/sponsor). Sponsorship keeps them working with every new release of the platforms they test.

## License

ISC, see [LICENSE](LICENSE).
