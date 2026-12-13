---
name: budibase-scenarios
description: Write webship-js scenarios for a Budibase site of the Webship Workspace from phrases that exist — the Budibase step pack's steps by area (the sign-in and its refusal, the account menu, the side bar and the settings each role sees, the workspace home and its apps, the people and their access, the app builder with its screens, components, settings, actions, setting live and publishing, and a published app with its fields, pickers, buttons, notifications, texts, table, dialogs, pages, the navigation of a role and the apps portal), the handles of the users registry, the traps found on a real site, and three features that pass on a site built with the default accounts and the test app. Use when writing or fixing a scenario for a Budibase site, choosing a step for the app builder or an app, or turning a manual check of a role, a page or an app into a feature.
---

# budibase-scenarios

Scenarios for a site built with the Budibase plugin (`bash cmd-budibase-project.sh <site> --install --add-users`,
the free self-hosted release with the workspace Webship Orders and its test app Orders) in a container-based workspace
(DDEV by default), tested with webship-js and `@webship-js/budibase-steps` once `bash cmd-tools-testing.sh <site>`
set the project up. Every phrase below exists in the pack or in webship-js; a scenario names no platform.

## Accounts

- `Given I am a logged in user with the "creator" user`: `administrator` (the first account, an Admin), `creator` (a
  Creator of Webship Orders: builds, sets live and publishes its apps) and `appuser` (an App user: the Basic role of
  its apps). `Given I am not logged in` for a visitor.
- The accounts are made through the site's own API (`cmd-tools-budibase-cli.sh <site> --add-users`); a suite never
  creates or deletes one, and never writes a password: it logs in by the handle. An invitation is tested through its
  refusal only, and nothing is sent.

## Steps by area

| Area | Phrases |
| --- | --- |
| Session | `I log in with the "creator" user`, `I log in as "…" with the password "…"`, `the login should be refused with "Incorrect password"`, `I should be logged in as "creator"`, `I should not be logged in`, `I sign out`, `I should see the sign-in form` |
| Menu and settings | `the account menu should offer "Log out"`, `the side bar should offer "Invite users"`, `I open the settings`, `the settings should offer "People"`, `the app should ask to sign in` |
| Workspace home | `I go to the workspace home`, `the workspace home should list the app "…"`, `the app "Orders" should be "Live"`, `I create the app "Webship test app"`, `I search the workspace for "…"`, `the workspace home should list "…"` / `nothing`, `I edit the app "…"` |
| People | `I open the people of the workspace` / `of the organisation`, `the person "creator" should have the access "Creator"`, `I search the people for "…"`, `the people should include "…"`, `I try to invite "not-an-email"`, `the invitation should be refused` |
| App builder | `I add the screen "/help"`, `the app should have the screen "/help"`, `I add the "Button" component to the screen`, `I name the component "SayHello"`, `I select the component "…"`, `the screen should have the component "…"`, `I set the "Text" setting to "…"`, `the "Text" setting should be "…"`, `I make "On click" show the notification "…"`, `"On click" should have 1 action`, `the preview should show "…"`, `I set the app live`, `the app should be live`, `I publish the workspace`, `the workspace should be published`, `I open the live app` |
| A published app | `I am using the app "Orders"`, `I fill in the app field "Customer name" with "…"`, `the app field "…" should contain "…"`, `I press the app button "Say hello"`, `the app should show the notification "…"`, `the app should show the text "…"`, `I choose "Shipped" in the app picker "Status"`, `the app picker "Status" should show "…"`, `the app table should show 3 rows`, `the app table should show a row with "…"`, `the app table column "Customer" should read "…"`, `the app should show the dialog "…"`, `I close the app dialog`, `I go to the app page "About"`, `I open the app page at "/manage"`, `the app page "/about" should be open`, `the app navigation should offer "Manage"`, `I open the apps portal`, `the apps portal should list "Orders"`, `I open the app "Orders" from the portal` |

The pack's README lists every step with what it does; each step's JSDoc in its `tests/step-definitions/` gives five
ways to write it and what it says when it fails.

## A whole scenario

A creator builds a button that greets, sets the app live and uses it:

```gherkin
Feature: Building and publishing
  Scenario: A creator builds a button that greets, and publishes it
    Given I am a logged in user with the "creator" user
    When I create the app "Webship test greeter"
    And I add the "Button" component to the screen
    And I name the component "SayHello"
    And I set the "Text" setting to "Say hello"
    And I make "On click" show the notification "Hello Webship"
    And I set the app live
    Then the workspace should be published
    When I open the live app
    And I press the app button "Say hello"
    Then the app should show the notification "Hello Webship"
```

## Traps found on a real site

- The free plan holds one workspace: a suite creates apps inside "Webship Orders", never a workspace.
- The site allows 10 sign-ins per address in 15 minutes (the plugin's site raises it) and locks an account after 5
  failed sign-ins: test a refusal with an address that is no account's.
- An account keeps 3 sessions at most; a fourth sign-in ends the oldest. The pack signs in again when it must.
- A refused sign-in is a notification that stays and covers the page until it is closed; the pack closes it.
- A new app is "Not Deployed" until it is set live ("Set live" publishes the workspace too).
- Publishing copies the screens, not the rows of a table.
- An App user does not see a page of the Admin role in the navigation, and its address sends the user home.

## Examples

- [`examples/session.feature`](examples/session.feature): the sign-in and out, a refusal, the side bar, the account menu and the settings of each role, a visitor at a published app.
- [`examples/workspaces-and-editor.feature`](examples/workspaces-and-editor.feature): the workspace home and its search, an app created, the people and their access, an invitation's refusal, a button built, set live and published, a screen added.
- [`examples/app.feature`](examples/app.feature): the test app's form and notification, picker, table, dialog, pages, the navigation of a role and the apps portal.

Copy them into `tests/features/` of a project of a site built with `--install --add-users` and run them:

```bash
bash cmd-tools-testing.sh <site> --run --path tests/features/session.feature
```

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
- **For Budibase.** Start with `ch10-authentication-authorization.md` (sign-ins, refusals and what each role
  may do), `ch07-waiting-dynamic-content.md` (waiting on the site's own signals, never on the clock) and
  `ch06-form-testing-recipes.md` (the fields, selects and buttons of an app).
