Feature: The Contao plugin on the dashboard
  Once the plugin is activated and installed, the sites folders offer the Contao builder, each
  AI folder lists the items of its kind the plugin ships, and the Plugins page lists the plugin
  with its steps.

  # Settings lists every plugin that was added; the package and what the plugin ships are on its own page.
  Scenario: Settings lists the plugin, and its own page names its package and what it ships
    Given I am on "/settings"
     Then I should see "Contao"
     When I go to "/settings/plugin/contao"
     Then I should see "@webship.co/workspace-contao"
      And I should see "cmd-contao-project.sh"
      And I should see "contao-site-builder"

  Scenario: A sites folder offers the Contao builder
    Given I am on "/dev"
     Then "option[value='cmd-contao-project.sh']" should be attached

  # The AI folders are searched by name: with every plugin on, a folder lists more than one page of items.
  Scenario: The AI Agents folder lists the agents the plugin ships
    Given I am on "/ai-agents?q=contao-"
     Then I should see "contao-site-builder"
      And I should see "contao-tester"

  Scenario: The AI Skills folder lists the skill the plugin ships
    Given I am on "/ai-skills?q=contao-scenarios"
     Then I should see "contao-scenarios"

  Scenario: The AI Commands folder lists the command the plugin ships
    Given I am on "/ai-commands?q=contao-test"
     Then I should see "contao-test"

  Scenario: The AI Prompts folder lists the prompts the plugin ships
    Given I am on "/ai-prompts?q=contao-"
     Then I should see "contao-build-and-test"
      And I should see "contao-scenarios-for-a-screen"
