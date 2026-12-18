# @webship.co/workspace-contao

<!-- links:start -->
**Links:** [npm](https://www.npmjs.com/package/@webship.co/workspace-contao) · [GitHub](https://github.com/webship/workspace-contao) · [Issues](https://github.com/webship/workspace-contao/issues) · [Changelog](https://github.com/webship/workspace-contao/blob/1.0.x/CHANGELOG.md) · [Docs](https://webship.co/docs/webship-workspace/1.0.x/plugins/contao) · [Webship Workspace](https://webship.co/docs/webship-workspace/1.0.x)
<!-- links:end -->

Contao for the [Webship Workspace](https://github.com/webship/workspace) dashboard: a builder that makes a real
Contao site in a container from the Managed Edition (the long-term support line 5.7, or 6.0), with the test content
of the step pack on request, a console tool for the sites it built, the default accounts of the back end and the
front end, the [Contao step pack](https://github.com/webship/contao-steps) wired into the workspace's testing setup,
and its AI items — two agents, a skill, a command and two prompts — each listed in the workspace folder of its kind.

The workspace is container-based (DDEV by default): a Contao project is a row like any other, so the row menus the
core draws (start, stop, launch, backup, clone, remove, tests) work on it unchanged.

It is made from the reference platform plugin, `@webship.co/workspace-wordpress`.

## Install

```bash
cd ~/workspace
bash core/scripts/plugins.sh --require @webship.co/workspace-contao --with-needs   # npm install into the dashboard
bash core/scripts/plugins.sh --activate contao --with-needs                         # plugins.contao in settings.yml
bash core/scripts/plugins.sh --install contao                                       # commands, functions, args, AI items
bash core/scripts/plugins.sh --configure contao                                     # nothing to configure: it has no settings file
```

Or the same steps with the core's command line, from the workspace: `webship-workspace plugin require contao --with-needs`, then `plugin activate`, `plugin install` (and `plugin configure`) with the same name.

The same four steps are buttons on the dashboard's **Settings → Plugins** page. `--install` is idempotent.
`--uninstall` removes what it placed; an AI item you edited stays.

Everything the plugin carries lands in the folder it belongs to, when that folder is an active workspace folder:

| What | Lands in |
| --- | --- |
| `cmd-contao-project.sh`, `cmd-tools-contao-cli.sh` | every active sites folder: `dev/`, `test/`, `sandboxes/`, `demos/` |
| The agents `contao-site-builder`, `contao-tester` | `ai-agents/` |
| The skill `contao-scenarios` | `ai-skills/` |
| The command `/contao-test` | `ai-commands/` |
| The prompts `contao-build-and-test`, `contao-scenarios-for-a-screen` | `ai-prompts/` |

There they are listed like any other item of the folder, and installed into Claude Code from there.

## What it needs

A workspace starts empty, so the manifest says what else this plugin needs (`needs`):

- one sites folder, for the builder and the tool: `dev`, `test`, `sandboxes`, `demos` (`dev` is the one added when none is there). The folder also carries `cmd-tools-testing.sh` and the Users tools this plugin's hooks answer to.
- `ai-agents`, `ai-skills`, `ai-commands` and `ai-prompts`: the AI folders its agents, its skill, its command and its prompts are placed in.

`--require` says so, `--activate` and `--install` stop until the workspace has them, and `--with-needs` adds what is missing first:

```bash
bash core/scripts/plugins.sh --activate contao --with-needs   # dev and the four AI folders are required, activated and installed first
bash core/scripts/plugins.sh --install contao
```

Everything the builder runs for a site runs in the site's own container, through the container tool the workspace already needs: Composer and PHP are the web container's. The plugin asks for no command of its own on the machine.

## What the package holds

| Path | What it is |
| --- | --- |
| `commands/cmd-contao-project.sh` | The builder, in the Build list as **Contao (Managed Edition)**, installed into every sites folder |
| `commands/cmd-tools-contao-cli.sh` | The console tool for one site: what the site is and its accounts, a command of the site's console, updates, the default accounts |
| `scripts/functions/fun-contao.sh` | The bash functions behind both, sourced by bootstrap once installed; the names the core's tools look for (`set_contao_users`, `add_contao_users`, `cancel_contao_users`, `testing_configure_contao`) |
| `scripts/args/arg-contao.sh`, `arg-contao-cli.sh` | Their argparse; the Build form draws the builder's flags from the first |
| `scripts/site/contao-data.php` | The site's data script: the files and the test content of the step pack, and the default accounts, written through the site's own database connection |
| `testing/site.feature` | The first feature a Contao project gets when testing is set up |
| `ai/agents/contao-site-builder.md` | The agent that builds and maintains Contao sites with these commands |
| `ai/agents/contao-tester.md` | The agent that writes and runs scenarios with the Contao step pack |
| `ai/skills/contao-scenarios/` | The skill: the step pack's phrases by area, the traps found on a real site, three example features |
| `ai/commands/contao-test.md` | The slash command `/contao-test <site>`: set up, match every step, run, report |
| `ai/prompts/contao-build-and-test.md`, `contao-scenarios-for-a-screen.md` | Two prompts: whole launch commands for a new session |
| `src/index.ts` | `register(api)`: what the assistant is told about Contao here |
| `features/contao.feature` | Scenarios for the dashboard's own browser suite |

The `workspacePlugin` block in `package.json` is the manifest the installer reads.

## What is different from the reference

DDEV has no project type for Contao, so the plugin keeps the shape of the reference and changes only this:

| | WordPress (the reference) | Contao |
| --- | --- | --- |
| Project | `--project-type=wordpress` | `--project-type=php --docroot=public` |
| Recognised by | The DDEV project type | The plugin's claim, `.ddev/config.contao.yaml` (a DDEV config overlay that sets `WEBSHIP_PLATFORM=contao` in the web container's environment), or the site's console and the Managed Edition in `composer.json` |
| Database | The container tool's default, settings written by the tool | The container's own database, named in `.env.local` (with DDEV's mail catcher) |
| Memory | The container tool's default | A cap beside the claim: `.ddev/docker-compose.contao-memory.yaml` (web 1 GB, database 512 MB) |
| Getting the code | `wp core download` | `composer create-project contao/managed-edition:<line>.*`, in the web container |
| Install | `wp core install` | `contao:migrate`, and the workspace account as the first administrator |
| Accounts | WP-CLI | The site's data script, run with the site's PHP for the time of the call |

The claim matters for the core's menus: from core 1.0.27 the Tests and Users menus give a project the test users of
the plugin that claims it, so a `php` project this plugin built gets the Contao accounts, never another list.

## Users and roles

The accounts the plugin makes on a site, the ones a scenario signs in as, each with a real role of Contao (the build makes them with its own tools).

| User | Role in Contao | What they can do |
| --- | --- | --- |
| `administrator` | Administrator (back end) | Everything |
| `editor` | back-end group Editors | Articles, news, events, files |
| `member` | front-end member group Members | Member login, protected pages |

Roles as Contao documents them: https://docs.contao.org/5.x/manual/en/user-management/users/

## The commands

Run them from a sites folder. `--help` is safe on both.

### Build a site

```bash
cd ~/workspace/dev
bash cmd-contao-project.sh mysite --install --add-users --test-content
```

| Flag | What it does |
| --- | --- |
| `--install` | Set up the database with the site's own migrations; the workspace account is the first administrator of the back end |
| `--test-content` | With `--install`: the test content of the step pack: a theme and a layout, a page tree (Home, News, Events, About and Team, Contact and Thank you, Member login, Members area and the error pages), an article on each page, 12 news (5 a page), 4 coming events, the contact form, the member login, the "Editors" user group and the "Members" member group |
| `--add-users` | With `--install`: add the default accounts |
| `--version <x>` | The release line: `5.7` (long-term support, the default) or `6.0` |
| `--php-version <x>` | The PHP of the project container (8.4 by default) |
| `--launch` | Open the site when it is ready |

The site answers at `https://mysite.ddev.site`, its back end at `/contao`. The build runs `ddev config
--project-type=php --docroot=public` with the Node.js of the workspace (24), leaves the claim and the memory cap in
`.ddev/`, and makes the site with Composer in the web container. A project of the same name is deleted first.

### Work on a site

```bash
bash cmd-tools-contao-cli.sh mysite                                    # version, address, accounts
bash cmd-tools-contao-cli.sh mysite --run "contao:user:list"
bash cmd-tools-contao-cli.sh mysite --update                           # Composer packages and the migrations
bash cmd-tools-contao-cli.sh mysite --add-users                        # the default accounts
bash cmd-tools-contao-cli.sh mysite --cancel-users                     # delete them
```

### The default accounts

| Account | Address | Where | Handle in the tests |
| --- | --- | --- | --- |
| `administrator` | `administrator@example.com` | back end, an administrator | `administrator` |
| `editor` | `editor@example.com` | back end, the "Editors" group (articles, news, events and files) | `editor` |
| `member` | `member@example.com` | front end, the "Members" group | `member` |

Each account has the password of the workspace's other default lists. They are for local sites and for tests; the
site's first administrator is the workspace account and is never written into a test.
`bash cmd-tools-contao-cli.sh mysite --add-users` and `bash cmd-tools-add-users.sh mysite contao` add the same list;
adding them again gives them back their password. On a site without the test content, the groups are made with the
accounts (the editor's group lists the content modules, without the access rights of a page tree).

### Test a site

```bash
bash cmd-tools-testing.sh mysite                 # webship-js, the step pack, the users registry, a first feature
bash cmd-tools-testing.sh mysite --run           # run the suite in the container
bash cmd-tools-testing.sh mysite --run --path tests/features/site.feature
```

`cmd-tools-testing.sh` is the workspace's own. For a Contao project it also adds `@webship-js/contao-steps` to
`package.json`, lists its step definitions in `cucumber.js` after webship-js's own, writes the users registry (the
handles above with the area each logs in to, overridable with `CONTAO_<HANDLE>_USERNAME` and
`CONTAO_<HANDLE>_PASSWORD`), the back end and the member login page (`backEndPath`, `memberLoginPath`) and the tags
that keep the pack's must-fail lane out of a normal run, places `tests/features/site.feature` when the project has
none, and makes sure the default accounts are on the site. Run it again and it adds what is missing and keeps what
you changed.

`tests/features/site.feature` passes on a site built with `--install --add-users --test-content`, and so do the
features of the step pack.

## The AI items

`ai/` in the package holds one folder per kind, the manifest's `ai` block names each item, and `--install` places it
in the workspace folder of that kind.

| Kind | Item | Use it to |
| --- | --- | --- |
| Agent | `contao-site-builder` | Build, update, maintain or remove a Contao site with the commands above, in containers only |
| Agent | `contao-tester` | Set the testing stack up, look at the site in the Playwright MCP browser first, write scenarios from the pack's steps and run them; it never creates an account in a suite and never writes a platform name into a step phrase |
| Skill | `contao-scenarios` | Write a scenario from phrases that exist: the pack's steps by area, the handles of the users registry, the traps found on a real site, and three features that pass on the test content |
| Command | `/contao-test <site> [feature or @tag]` | Run the suite of a site from inside a session: set up when missing, match every step, run, report what failed and why |
| Prompt | `contao-build-and-test` | Start a session that builds a site, says what it is, sets the testing stack up and runs the first feature |
| Prompt | `contao-scenarios-for-a-screen` | Start a session that writes and runs the scenarios of one screen (a module of the back end, or a page of the front end) |

After `--install` each is in its folder on the dashboard. **Install** there puts an agent, a skill or a command into
Claude Code (`~/.claude/agents`, `~/.claude/skills`, `~/.claude/commands`), or from the command line:

```bash
cd ~/workspace/ai-agents   && bash cmd-tools-ai-items.sh contao-tester --install
cd ~/workspace/ai-skills   && bash cmd-tools-ai-items.sh contao-scenarios --install
cd ~/workspace/ai-commands && bash cmd-tools-ai-items.sh contao-test --install
```

A prompt is not installed: it is the whole `claude …` launch command of a new session, and the dashboard's **New
screen** form lists it as a template. By hand, fill the placeholders in and run the command of the file from the
folder it names.

The items are written for any AI CLI, with Claude Code as the default shape: the frontmatter and the file layout are
Claude Code's, the body of each item is plain Markdown that names no tool or feature of one CLI, a command says in
words what its arguments are, and the text between the triple quotes of a prompt can be given to another AI CLI as
it is.

Every step phrase the items show is checked against the definitions of the step pack and of webship-js
(`tests/fixtures/step-definitions.txt`), and every command and flag against the plugin's own.

## Develop it

```bash
npm install     # builds dist/ (TypeScript)
npm run lint
npm test        # the manifest, the commands, the AI items, the functions against a scaffolded project
```

CI runs the same on Node.js 24 and 26, parses every shell script, and runs the plugin's `features/contao.feature`
against a dashboard with this plugin installed (`webship/workspace/.github/workflows/plugin-browser-suite.yml`).

## Languages

The strings this plugin draws are in `i18n/en.json`, written from the sources by the core's extractor, and translated in `i18n/ar.json`, which the manifest's `translations` ships. On a dashboard drawn in Arabic the plugin's menus, pages and settings labels are in Arabic; an older dashboard shows the English text.

After changing a text a person reads, run `WORKSPACE_APP=<core>/core/workspace-app npm run i18n` and add its translation to each catalog: `npm test` fails on a string that is not in the catalogs.

## Sponsor

Webship-js, its step packs, Webship Workspace and its plugins are free and open source. If they help your team, please [sponsor Webship](https://webship.co/sponsor). Sponsorship keeps them working with every new release of the platforms they test.
