---
name: contao-scenarios
description: Write and run webship-js scenarios for a Contao site of the Webship Workspace with the Contao step pack (`@webship-js/contao-steps`) — the phrases of the pack by area (the sessions of the back end and of the members, the back-end menu and its refusals, records and their operations, edit forms, messages and files, the front-end modules), the handles of the users registry, and the workspace command that runs them in the site's container. Use when asked to "write a scenario for this Contao site", "test the news back end", "which step is there for a field error", "add a feature for the member login", or when a `.feature` file of a Contao project is being written or fixed.
argument-hint: '<site> [what to cover]'
---

# contao-scenarios

Scenarios for a Contao site of a Webship Workspace (`~/workspace`, container-based, DDEV by
default), written from the steps of [`@webship-js/contao-steps`](https://github.com/webship/contao-steps)
and of [webship-js](https://github.com/webship/webship-js) itself, and run in the site's container
by the workspace's own command. It comes with the Contao plugin (`@webship.co/workspace-contao`),
like the builder (`cmd-contao-project.sh`), the console tool (`cmd-tools-contao-cli.sh`) and
the agents `contao-site-builder` and `contao-tester`.

## Where everything is

| What | Where |
| --- | --- |
| The site | `~/workspace/<folder>/<site>`, at `https://<site>.ddev.site`, the back end at `/contao` (`<folder>` is a sites folder: `dev`, `test`, `sandboxes`, `demos`) |
| The suite's configuration | `<site>/cucumber.js`: the step definitions it loads, the users registry (`worldParameters.users`, each with its `area`), the back end and the member login page (`backEndPath`, `memberLoginPath`) |
| The features | `<site>/tests/features/*.feature` (`site.feature` is the first one the setup wrote) |
| The pack's steps | `<site>/node_modules/@webship-js/contao-steps/tests/step-definitions/*.steps.js` |
| webship-js's steps | `<site>/node_modules/webship-js/tests/step-definitions/*.js` |
| The reports | `<site>/tests/reports/` |

## The order of work

1. **Make sure the testing stack is there.** From the sites folder:
   ```bash
   cd ~/workspace/<folder>
   bash cmd-tools-testing.sh <site>
   ```
   It adds webship-js, the step pack, the users registry, the back end and member login addresses and
   `tests/features/site.feature`, and makes sure the default accounts are on the site. It is safe
   to run again: it adds what is missing and keeps what was changed.
2. **Read the installed steps before writing a phrase.** They are the source of truth: the pack
   moves, and a phrase from memory is a guess.
   ```bash
   cd ~/workspace/<folder>/<site>
   grep -hE "^(Given|When|Then)\(" node_modules/@webship-js/contao-steps/tests/step-definitions/*.steps.js
   ```
   Every step carries a comment block with five examples above it; open the file when a phrase
   is not obvious.
3. **Look at the page first** (the Playwright MCP browser, a tab of your own) when the scenario
   is about a page you have not seen: the operations a record offers, the labels of the fields, the messages.
4. **Write the feature** in `<site>/tests/features/`, from phrases that exist (the lists below).
   webship-js's own steps come first; a pack step only where it says more.
5. **Match every step without a browser**, then run the feature, then the suite:
   ```bash
   cd ~/workspace/<folder>
   bash cmd-tools-testing.sh <site> --dry-run --path tests/features/<name>.feature
   bash cmd-tools-testing.sh <site> --run --path tests/features/<name>.feature
   bash cmd-tools-testing.sh <site> --run --tags "@critical"
   bash cmd-tools-testing.sh <site> --run
   ```
   A dry run says `Undefined` for a phrase no definition matches: fix the phrase, do not write a
   step for it.

## Accounts: a handle, never a password

A scenario logs in by a handle of the users registry. The default accounts are on a site built
with `--install --add-users` already (`bash cmd-tools-contao-cli.sh <site> --add-users` writes them
again, with their password).

| Handle | Area | What the site lets it do |
| --- | --- | --- |
| `administrator` | back end | Everything: an administrator |
| `editor` | back end | Articles, news, events and the files of `files/content` (the "Editors" group) |
| `member` | front end | The member login and the protected pages of the "Members" group |

```gherkin
Given I am a logged in user with the "editor" user
Then the back end should show "editor" as the logged in user
Given I am a logged in user with the "member" user
Then I should be logged in as a member
```

## The phrases, by area

Each line is a phrase the pack or webship-js defines, and each one passed on a site built with
`bash cmd-contao-project.sh <site> --install --add-users --test-content`.
Most `should` steps also take the negative: `should not see`, `should not be`, `should not offer`.

### The sessions

```gherkin
Given I am an anonymous user
Given I am a logged in user with the "editor" user
When I log in as "editor" with the login form
When I log in to the back end with the username "editor" and the password "wrong-password"
When I log in as a member with the username "member" and the password "wrong-password"
When I log out
Then I should be logged in to the back end
Then I should not be logged in as a member
Then I should see the login form
Then the member login should say "You are logged in as member."
```

### The back end

```gherkin
When I go to the "News" module of the back end
Then the back-end menu should offer the "Articles" module
Then the back-end menu should not offer the "Pages" module
Then the back-end page should be "News › News"
Then I should see the back-end dashboard
Then the back end should refuse me the "Users" module
When I open the back-end address "?do=page&act=edit&id=2"
Then the back end should refuse it with "is not allowed for user"
```

### Records

```gherkin
When I expand all the records
Then I should see the record "Sample news 12"
Then the list should show 12 records
Then the record "Team" should be inside "About"
When I use the "News items" operation of the record "News"
When I use the "Delete" operation of the record "Webship test article"
When I use the "Unpublish" operation of the record "Team"
Then the record "Team" should be published
Then the record "About" should offer the "New inside" operation
When I use the "New" operation of the list
When I paste it at the top
When I paste it into the folder "files/content"
When I search the list for "Sample news 05"
When I reset the search of the list
Then the list should say that there are no records
```

### Forms, messages and files

```gherkin
When I fill in the "Title" field with "Webship test article"
When I write "A paragraph written by the suite." in the "Text" editor
When I choose "Headline" in the "Element type" field
When I tick the "Publish article" check box
When I save the record
When I save and close the record
When I try to save the record
When I send the form without the browser's checks
Then the form should not be sent because the "Title" field is empty
Then the "Date" field should show an error containing "YYYY-MM-DD"
Then the "Article alias" field should hold "webship-test-article"
Then I should see the confirmation "The data has been purged"
Then I should see the error "Login failed"
When I press the "Purge data" button of the back end
When I upload the file "tests/fixtures/webship-upload.txt"
```

### The front end

```gherkin
Then the main navigation should have "News"
Then "News" should be the current page of the main navigation
When I follow "Events" in the main navigation
Then the breadcrumb should be "Webship Test Site › News"
Then the news list should show 5 items
Then the event list should show "Sample event 01"
When I open "Sample news 12" in the news list
Then I should see the news item "Sample news 12"
Then the pagination should say "Page 1 of 3"
When I go to page "Next" of the list
Then the page heading should be "Page not found"
```

`I am an anonymous user`, `I am on the homepage`, `I go to "/news"`, `I should see "<text>"` and
`the response status code should be 404` are webship-js's own steps, used as they are and never
redefined for this platform.

## Traps found on a real site

- **The back end draws its pages in place.** It loads a page without a page load and says so with
  an event; the pack's steps wait for it. Never wait on the clock.
- **"New" creates the record at once.** Its form opens on a record that is already there: a scenario
  that gives up on it deletes it again. A list of content elements first asks for the position
  (`I paste it at the top`).
- **The browser refuses an empty mandatory field.** The back end marks mandatory fields `required`, so
  the form is never sent: assert it with `the form should not be sent because the "Title" field is
  empty`. The site's own refusals (a date in the wrong format) come back with the error under the
  field: send with `I try to save the record`, then read the field's error.
- **A search stays.** The back end remembers the search of a list for the account: reset it
  before the scenario ends (`I reset the search of the list`).
- **Trees remember their branches.** Say `I expand all the records` before naming a record deep in
  a tree.
- **Publishing switches in place.** The icon changes at once and the record a moment later; the
  step waits for the back end's answer before the next page is opened.
- **An error page makes the browser log "Failed to load resource".** A 401, 403 or 404 page and a
  form the back end refuses (422): tag the scenario `@js-off`.

## Rules

- **No account is created in a suite.** No user or member made in a hook, no step that adds one.
- **Never the workspace account.** The site's first administrator is not in the registry.
- **No password in a feature file**, except where a wrong password is the subject.
- **No platform name in a step phrase**: `I go to the "News" module of the back end`, never a phrase
  that names the platform. The same holds for a custom step.
- **What a scenario adds, it deletes** in the same scenario: an article added is deleted at its end, a
  page unpublished is published again.
- **A custom step is the last resort**: look in the pack and in webship-js first, write it in
  `<site>/tests/step-definitions/` with a comment block and examples, and say it may belong in
  the pack.
- **Everything runs in the container**, through `cmd-tools-testing.sh`. Never `npx cucumber-js`
  or `npx playwright` on the host.
- **A failing scenario is a result.** No `@wip`, no longer timeout, no looser assertion to turn a
  run green: say what the site did.

## Examples that run

`examples/` holds three features that pass on a site built with
`bash cmd-contao-project.sh <site> --install --add-users --test-content`. Copy one into the suite and run it:

```bash
cp ~/workspace/ai-skills/contao-scenarios/examples/session.feature ~/workspace/<folder>/<site>/tests/features/
cd ~/workspace/<folder>
bash cmd-tools-testing.sh <site> --run --path tests/features/session.feature
```

| Feature | What it shows |
| --- | --- |
| `examples/session.feature` | The back-end login, a refused login, logging out; the member login and a protected page |
| `examples/back-end-records.feature` | An article refused without a title; an article with a text element, seen on the page and deleted |
| `examples/front-end.feature` | The navigation and the breadcrumb, the news and event lists, the contact form and its refusals, the 404 page |

## The book

For any automated functional testing in this work (a Gherkin feature, a step definition, choosing a
step, a test run and its failures), read the book *Automated Functional Testing Recipes* first.

- **Where.** Use the first that exists: `.claude/automated-functional-testing-recipes/` in the project,
  `~/.claude/automated-functional-testing-recipes/` (installed by webship/webship-js-ai-agent,
  webship/webship-js-skills or webship/ai-agents), or
  https://github.com/webship/webship-js-ai-agent/tree/2.0.x/automated-functional-testing-recipes
- **How.** Its `README.md` first, then the chapter that matches the task (one file per chapter,
  named by its subject), not the single complete file.
- **Which wins.** The installed webship-js package and the step pack are the source of truth for
  step phrasing. When they differ from the book, follow them and say so.
- **For Contao.** Start with `ch10-authentication-authorization.md` (logins, sessions, roles
  and protected pages), `ch06-form-testing-recipes.md` (forms, validation and their messages),
  `ch33-complete-step-definition-reference.md` (every built-in step) and `ch21-when-tests-go-bad.md`
  (flaky, brittle and slow scenarios).
