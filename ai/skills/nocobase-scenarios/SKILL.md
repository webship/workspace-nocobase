---
name: nocobase-scenarios
description: Write webship-js scenarios for a NocoBase site of the Webship Workspace from phrases that exist — the NocoBase step pack's steps by area (the sign-in and its refusals, the sign-up form's and the password change's refusals, switching roles, the menu of pages, a page's table of records with its rows, columns, filter and buttons, the popups that add, view, edit and delete a record with their forms, errors and messages, and the settings with collections and fields, users and roles, plugins and the UI editor), the handles of the users registry, the traps found on a real site, and three features that pass on a site built with the default accounts and the test page. Use when writing or fixing a scenario for a NocoBase site, choosing a step for a page or the settings, or turning a manual check of a role, a page or a form into a feature.
---

# nocobase-scenarios

Scenarios for a site built with the NocoBase plugin (`bash cmd-nocobase-project.sh <site> --install --add-users`,
the Community Edition with the collection Orders and the page Orders of the menu) in a container-based workspace (DDEV
by default), tested with webship-js and `@webship-js/nocobase-steps` once `bash cmd-tools-testing.sh <site>` set
the project up. Every phrase below exists in the pack or in webship-js; a scenario names no platform.

## Accounts

- `Given I am a logged in user with the "manager" user`: `administrator` (the first account, Root, with Admin and
  Member too), `manager` (Admin: configures the interface, the data and the plugins) and `member` (Member: views
  every record, changes none). `Given I am not logged in` for a visitor.
- The accounts are made through the site's own API (`cmd-tools-nocobase-cli.sh <site> --add-users`); a suite never
  creates or deletes one, and never writes a password: it logs in by the handle. The sign-up form and the password
  change are tested through their refusals only.

## Phrases by area

| Area | Steps |
| --- | --- |
| Session | `I log in with the "manager" user`, `I log in as "member@example.com" with the password "…"`, `the login should be refused with "The username/email or password is incorrect"`, `I should see the sign-in form`, `I should be logged in as "manager"`, `I should not be logged in`, `I sign out` |
| Sign-up and password | `I go to the sign-up form`, `I sign up as "member" with the password "…" confirmed as "…"`, `the sign-up should be refused with "Username already exists"`, `I change my password from "wrong" to "…" confirmed as "…"`, `the password change should be refused with "Password mismatch"` |
| Roles and profile | `I should be able to switch to the roles "Root, Admin, Member"`, `I should not be able to switch roles`, `I switch to the role "Member"`, `my current role should be "Member"`, `my profile should show "manager@example.com" as the "Email"` |
| Menu and pages | `I go to the page "Orders"`, `I should be on the page "Orders"`, `the menu should have the page "Orders"` (`should not have`) |
| Table | `the table should show 5 rows`, `the table should count 5 records`, `the table should show a row with "Beta Foods"` (`should not show`), `the row with "Beta Foods" should show "Paid" in the column "Status"`, `the column "Total" should read "120, 80, 300, 45, 150"`, `I filter the table by "Customer" with "Beta"`, `I reset the filter of the table` |
| Buttons and row actions | `I press the button "Add new"`, `I should see the button "Add new"` (`should not see`), `I press "Edit" on the row with "Beta Foods"`, `I should see "Edit" on the row with "Beta Foods"` (`should not see`) |
| Forms and popups | `I fill in the form field "Customer" with "…"`, `I choose "Paid" in the form field "Status"`, `the form field "Customer" should contain "…"`, `I submit the form`, `the form field "Customer" should show the error "The field value is required"`, `the popup should show "Status : Paid"`, `the popup should be open` (`closed`), `I close the popup` |
| Messages and confirmations | `I should see the success message "Saved successfully"` (`error`, `warning`, `info` or none; `should not see`), `I should see the confirmation "Delete record" asking "Are you sure you want to delete it?"`, `I confirm`, `I cancel the confirmation` |
| Settings | `I should see the settings menu` (`should not see`), `the settings menu should offer "Plugin manager"`, `I open the settings "Users & Permissions"`, `I should not be able to open the settings "plugin-manager"` |
| Collections | `I go to the collections`, `the collections should include "Orders"`, `I create the collection "Webship test things" named "webship_test_things"`, `I delete the collection "Webship test things"`, `the collection "Orders" should have the field "Customer"` |
| Users, roles, plugins | `I go to the users`, `the user "manager" should have the roles "Admin"`, `the roles should include "Admin"`, `the role "Admin" should list the user "manager"`, `I search the plugins for "Access control"`, `the plugin "Access control" should be enabled` |
| UI editor | `I should be able to use the UI editor` (`should not be able to`), `I turn the UI editor on` (`off`), `I add the page "Webship test page" to the menu`, `I delete the page "Webship test page" from the menu` |

Text, links and fields elsewhere are webship-js's own: `I should see "…"`, `I go to "…"`, `I should be on "…"`.

## A scenario, start to end

A manager adds an order, edits it and deletes it again:

```gherkin
Feature: The orders
  Scenario: A record is added, edited and deleted
    Given I am a logged in user with the "manager" user
    When I go to the page "Orders"
    And I press the button "Add new"
    And I fill in the form field "Customer" with "Webship test order"
    And I choose "Paid" in the form field "Status"
    And I submit the form
    Then I should see the success message "Saved successfully"
    When I press "Edit" on the row with "Webship test order"
    And I choose "Shipped" in the form field "Status"
    And I submit the form
    Then the row with "Webship test order" should show "Shipped" in the column "Status"
    When I press "Delete" on the row with "Webship test order"
    And I confirm
    Then the table should not show a row with "Webship test order"
```

## Traps found on a real site

- Right after the sign-in page loads, the form may not answer its button yet; the pack presses it again until the site
  has the request.
- A record opens in a popup with an address of its own; a message (a toast) stays a few seconds: the pack notes every
  message the page shows.
- A role sees only the buttons and row actions it may use: the Member role of the test site sees "View", not "Edit" or
  "Delete", and has no settings menu and no UI editor.
- A required field that is empty shows "The field value is required" under it and the message "Save failed".
- The list of "Switch role" opens under the account's menu, whose lower entries ("Clear cache", "Restart
  application") cover it: never click there with a pointer; the pack's step chooses the role on its item.
- The sign-up form accepts any username, even one with spaces: never complete one in a suite (the step refuses to).

## Examples

- [`examples/session.feature`](examples/session.feature): the sign-in, its refusals, switching roles, the profile.
- [`examples/records.feature`](examples/records.feature): the table, the filter, a record's details, a required field, a record added, edited and deleted, a member's rights.
- [`examples/settings.feature`](examples/settings.feature): the settings menu of each role, the users and roles, the plugins, a collection and a menu page created and deleted.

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
- **For NocoBase.** Start with `ch10-authentication-authorization.md` (sign-ins, refusals and what each role
  may do), `ch07-waiting-dynamic-content.md` (waiting on the site's own signals, never on the clock) and
  `ch06-form-testing-recipes.md` (the fields, selects and buttons of a form).
