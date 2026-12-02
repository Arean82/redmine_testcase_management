require "application_system_test_case"
require "test_helper"
require File.expand_path('../../test_helper', __FILE__)

class ApplicationSystemTestCase
  browser = ENV["UI"] ? :firefox : :headless_firefox
  driven_by :selenium, using: browser, screen_size: [1024, 900]
end

class TestPlansImportTest < ApplicationSystemTestCase
  fixtures :projects, :users, :issues, :members, :member_roles, :roles, :issue_statuses,
           :groups_users, :trackers, :projects_trackers, :enabled_modules
  fixtures :test_plans, :test_cases

  def setup
    activate_module_for_projects
  end

  class Scenario < self
    def test_import_test_cases_without_failures
      @project = projects(:projects_003)
      generate_user_with_permissions([@project], [:view_project,
                                                  :view_issues, :add_issues,
                                                  :view_test_plans, :add_test_plans])
      login_with(@user.login)

      visit project_test_plans_path(@project)
      find("div.contextual>span.drdn").click
      click_on "Import"

      plugin_dir = Redmine::Plugin.find(:redmine_testcase_management).directory
      attach_file "file", File.join(plugin_dir, "test/fixtures/files/test_plans.csv")
      click_on "Next »"

      map_column("Field separator", "Comma")
      map_column("Field wrapper", "Double quote")
      map_column("Encoding", "UTF-8")
      click_on "Next »"

      map_column("Project", "eCookbook Subproject 1")
      map_column("Test Plan", "Test Plan")
      map_column("Status", "Status")
      map_column("User", "User")
      map_column("Estimated Bugs", "Estimated Bugs")
      map_column("Begin Date", "Begin Date")
      map_column("End Date", "End Date")
      map_column("Test Cases", "Test Cases")

      assert_difference "TestPlan.count", 3 do
        click_button "Import"
        assert page.has_content?("3 items have been imported")
      end
    end
  end

  class ImportMenu < self
    def test_show_import_menu
      @project = projects(:projects_003)
      generate_user_with_permissions([@project], [:view_project,
                                                  :view_issues, :add_issues,
                                                  :view_test_plans, :add_test_plans])
      login_with(@user.login)

      visit project_test_plans_path(@project)
      # Click ... and show dropdown menu
      find("div.contextual span.drdn-trigger").click
      assert_equal I18n.t(:button_import),
                   find("div.drdn-content div.drdn-items a.icon-import").text
    end

    def test_missing_add_issues_permission
      @project = projects(:projects_003)
      generate_user_with_permissions([@project], [:view_project,
                                                  :view_issues,
                                                  :view_test_plans, :add_test_plans])
      login_with(@user.login)

      visit project_test_plans_path(@project)
      # Click ... and show dropdown menu
      find("div.contextual span.drdn-trigger").click
      assert_equal I18n.t(:button_import),
                   find("div.drdn-content div.drdn-items a.icon-import").text
    end

    def test_missing_add_test_plans_permission
      @project = projects(:projects_003)
      generate_user_with_permissions([@project], [:view_project,
                                                  :view_issues,
                                                  :view_test_plans])
      login_with(@user.login)

      visit project_test_plans_path(@project)
      # Click ... and show dropdown menu
      find("div.contextual span.drdn-trigger").click
      assert_raise do
        find("div.drdn-content div.drdn-items a.icon-import")
      end
    end
  end

  private

  # Redmine auto-maps columns whose header matches a known field, and the
  # mapping page only renders selects for the remaining columns. Select the
  # value when the select is present, otherwise rely on the auto mapping.
  def map_column(label, value)
    select value, :from => label if page.has_select?(label, :visible => :all)
  end

  def login_with(login_name, password="password")
    visit "/login"
    fill_in 'username', with: login_name
    fill_in 'password', with: password
    click_button 'login-submit'
  end

  def login_with_admin
    visit "/login"
    fill_in 'username', with: "admin"
    fill_in 'password', with: "admin"
    click_button 'login-submit'
  end
end
