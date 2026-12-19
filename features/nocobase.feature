Feature: The NocoBase plugin on the dashboard
  Once the plugin is activated and installed, the sites folders offer the NocoBase builder, each
  AI folder lists the items of its kind the plugin ships, and the Plugins page lists the plugin
  with its steps.

  # Settings lists every plugin that was added; the package and what the plugin ships are on its own page.
  Scenario: Settings lists the plugin, and its own page names its package and what it ships
    Given I am on "/settings"
     Then I should see "NocoBase"
     When I go to "/settings/plugin/nocobase"
     Then I should see "@webship.co/workspace-nocobase"
      And I should see "cmd-nocobase-project.sh"
      And I should see "nocobase-site-builder"

  Scenario: A sites folder offers the NocoBase builder
    Given I am on "/dev"
     Then "option[value='cmd-nocobase-project.sh']" should be attached

  # The AI folders are searched by name: with every plugin on, a folder lists more than one page of items.
  Scenario: The AI Agents folder lists the agents the plugin ships
    Given I am on "/ai-agents?q=nocobase-"
     Then I should see "nocobase-site-builder"
      And I should see "nocobase-tester"

  Scenario: The AI Skills folder lists the skill the plugin ships
    Given I am on "/ai-skills?q=nocobase-scenarios"
     Then I should see "nocobase-scenarios"

  Scenario: The AI Commands folder lists the command the plugin ships
    Given I am on "/ai-commands?q=nocobase-test"
     Then I should see "nocobase-test"

  Scenario: The AI Prompts folder lists the prompts the plugin ships
    Given I am on "/ai-prompts?q=nocobase-"
     Then I should see "nocobase-build-and-test"
      And I should see "nocobase-scenarios-for-an-area"
