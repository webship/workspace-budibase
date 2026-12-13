Feature: The site answers, its accounts sign in, and the test app works
  As the owner of the site
  I want the sign-in, each default account and the test app to work
  So that a build that came out broken is caught before anything else is tested

  # Placed by the workspace's testing setup as a starting point: it is yours to change.
  # The accounts are the default ones (cmd-tools-budibase-cli.sh --add-users); a scenario logs in by a handle of the
  # users registry in cucumber.js, so no password is written here. It passes on a site built with --install
  # --add-users (the workspace Webship Orders and its test app Orders).

  @critical
  Scenario: The sign-in form answers
    Given I am not logged in
    When I go to "/builder/auth/login"
    Then I should see the sign-in form

  Scenario: A creator signs in through the form and out again
    Given I am not logged in
    When I log in with the "creator" user
    Then I should be logged in as "creator"
    When I sign out
    Then I should not be logged in

  Scenario Outline: The <account> account signs in
    Given I am a logged in user with the "<account>" user
    Then I should be logged in as "<account>"

    Examples:
      | account       |
      | administrator |
      | creator       |
      | appuser       |

  Scenario: A wrong password is refused
    Given I am not logged in
    When I log in as "nobody@example.com" with the password "not-the-right-one"
    Then the login should be refused with "Incorrect password"

  Scenario: An App user uses the test app
    Given I am a logged in user with the "appuser" user
    And I am using the app "Orders"
    When I fill in the app field "Customer name" with "Webship"
    And I press the app button "Say hello"
    Then the app should show the notification "Hello Webship"
