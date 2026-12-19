Feature: The site answers, its accounts sign in, and the test page works
  As the owner of the site
  I want the sign-in, each default account and the test page to work
  So that a build that came out broken is caught before anything else is tested

  # Placed by the workspace's testing setup as a starting point: it is yours to change.
  # The accounts are the default ones (cmd-tools-nocobase-cli.sh --add-users); a scenario logs in by a handle of the
  # users registry in cucumber.js, so no password is written here. It passes on a site built with --install
  # --add-users (the collection Orders with its records, and the page Orders of the menu).

  @critical
  Scenario: The sign-in form answers
    Given I am not logged in
    When I go to "/signin"
    Then I should see the sign-in form

  Scenario: A manager signs in through the form and out again
    Given I am not logged in
    When I log in with the "manager" user
    Then I should be logged in as "manager"
    When I sign out
    Then I should not be logged in

  Scenario Outline: Each default account signs in
    Given I am a logged in user with the "<user>" user
    Then I should be logged in as "<user>"

    Examples:
      | user          |
      | administrator |
      | manager       |
      | member        |

  Scenario: A manager has the settings, a member has none
    Given I am a logged in user with the "manager" user
    Then I should see the settings menu
    Given I am a logged in user with the "member" user
    Then I should not see the settings menu

  Scenario: A wrong password is refused
    When I log in as "member" with the password "not-the-right-one"
    Then the login should be refused with "The username/email or password is incorrect"
    And I should not be logged in

  Scenario: A member reads the orders and may change none
    Given I am a logged in user with the "member" user
    When I go to the page "Orders"
    Then the table should show 5 rows
    And the row with "Beta Foods" should show "Paid" in the column "Status"
    And I should not see the button "Add new"
    When I press "View" on the row with "Beta Foods"
    Then the popup should show "Status : Paid"
