Feature: The site answers and its accounts work
  As the owner of the site
  I want the front page, the back end and each default account to work
  So that a build that came out broken is caught before anything else is tested

  # Placed by the workspace's testing setup as a starting point: it is yours to change.
  # The site is the Managed Edition with the step pack's test content (cmd-contao-project.sh <name> --install
  # --test-content --add-users); the accounts are the default ones (cmd-tools-contao-cli.sh --add-users). A scenario
  # logs in by a handle of the users registry in cucumber.js, so no password is written here.

  @critical
  Scenario: The front page is served with the main navigation
    Given I am an anonymous user
    And I am on the homepage
    Then the response status code should be 200
    And the main navigation should have "News"
    And "Home" should be the current page of the main navigation

  @critical
  Scenario: The back end shows its login form to a visitor
    Given I am an anonymous user
    Then I should not be logged in to the back end
    And I should see the login form

  Scenario Outline: The <account> account logs in to the back end and out
    Given I am a logged in user with the "<account>" user
    Then I should see the back-end dashboard
    And the back end should show "<account>" as the logged in user
    When I log out
    Then I should not be logged in to the back end

    Examples:
      | account       |
      | administrator |
      | editor        |

  Scenario: The member logs in on the front end and out
    Given I am a logged in user with the "member" user
    Then I should be logged in as a member
    When I log out
    Then I should not be logged in as a member

  @js-off
  Scenario: A wrong password is refused
    Given I am an anonymous user
    When I log in to the back end with the username "editor" and the password "not-the-password"
    Then I should see the error "Login failed"
    And I should not be logged in to the back end

  @js-off
  Scenario: An address the site does not have answers 404
    Given I am an anonymous user
    When I go to "/no-such-page-of-the-site"
    Then the response status code should be 404
