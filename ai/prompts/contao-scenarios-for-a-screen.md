Write and run webship-js scenarios for one screen of a Contao site: a module of the back end, or a page of the front end.

The launch command below is for Claude Code, the default; the text between the triple quotes can be given to another AI CLI as it is.

```
claude --permission-mode bypassPermissions """
Write scenarios for the <articles|news|events|files|pages|front end> screens of this site (its list or tree, the operations of a record, the edit form, what it refuses), and run them
# ~/workspace/<folder>/<site> · https://<site>.ddev.site (the back end at /contao) · container-based (DDEV by default)
# the phrases are in the contao-scenarios skill; the contao-tester agent is the one to hand this work over to
# look at the site first: in the Playwright MCP browser, in a tab of your own, open each page by hand once before writing its scenario
# a feature to write or a run to read: the book Automated Functional Testing Recipes first (its README.md, then the matching chapter), from .claude/automated-functional-testing-recipes/ in the project, ~/.claude/automated-functional-testing-recipes/ or https://github.com/webship/webship-js-ai-agent/tree/2.0.x/automated-functional-testing-recipes

What to cover:
<what a person does on these screens, and what the site must refuse, one per line>

Read the accounts and the installed steps first:
bash cmd-tools-contao-cli.sh <site>
grep -hE '^(Given|When|Then)\(' node_modules/@webship-js/contao-steps/tests/step-definitions/*.steps.js

Write one feature in tests/features/<screen>.feature, from phrases that exist: webship-js's own steps first
(opening a page, a text on it, the status of a page), the pack's where they say more
(a module of the back end, a record and its operations, a field of the edit form, the news list, the breadcrumb).
Log in by the handle of the users registry (administrator, editor, member):
no password in the feature, no account created by a scenario,
no platform name in a step phrase, and what a scenario adds it deletes at its end (a search it resets).

Then, from the sites folder (cd ..):
bash cmd-tools-testing.sh <site> --dry-run --path tests/features/<screen>.feature
bash cmd-tools-testing.sh <site> --run --path tests/features/<screen>.feature

A failing scenario is a result: tell me what the site did, do not loosen the scenario.
When you are done: the scenarios, the result of the run, and any step you could not find in the pack
"""
```
