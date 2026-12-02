Redmine::Plugin.register :redmine_testcase_management do
  name 'Redmine Testcase Management'
  author 'Arean Narrayan'
  description 'Test plans, test cases, steps and execution results for Redmine'
  version '2.0.0'
  url 'https://github.com/Arean82/redmine_testcase_management'
  author_url 'https://github.com/Arean82'
  requires_redmine version_or_higher: '7.0'

  # The project module intentionally keeps its historical id, so existing
  # project enablement (enabled_modules.name) survives the plugin id rename.
  project_module :testcase_management do
    #permission :manage_test_cases, {
    #  :test_cases => [:index, :show, :new, :create, :edit, :update, :destroy, :statistics, :auto_complete, :bulk_edit, :bulk_update],
    #  :test_plans => [:index, :show, :new, :create, :edit, :update, :destroy, :statistics, :assign_test_case, :unassign_test_case, :context_menu],
    #  :test_case_executions => [:index, :show, :new, :create, :edit, :update, :destroy],
    #}

    permission :view_test_cases, {
      :test_cases => [:index, :show, :statistics, :auto_complete, :print],
    }, read: true
    permission :add_test_cases, {
      :test_cases => [:index, :show, :new, :create, :imports, :import_template],
    }
    permission :edit_test_cases, {
      :test_cases => [:index, :show, :edit, :update, :bulk_edit, :bulk_update, :list_context_menu],
    }
    permission :delete_test_cases, {
      :test_cases => [:index, :destroy, :bulk_delete, :list_context_menu],
    }

    permission :view_test_plans, {
      :test_cases => [:index, :show, :auto_complete],
      :test_plans => [:index, :show, :statistics, :print],
      :test_case_executions => [:index, :show],
    }, read: true
    permission :add_test_plans, {
      :test_cases => [:index, :show, :auto_complete],
      :test_plans => [:index, :show, :new, :create, :assign_test_case, :unassign_test_case, :imports, :import_template],
    }
    permission :edit_test_plans, {
      :test_cases => [:index, :show, :auto_complete],
      :test_plans => [:index, :show, :edit, :update, :bulk_edit, :bulk_update, :assign_test_case, :unassign_test_case, :show_context_menu, :list_context_menu, :reorder, :copy],
    }
    permission :delete_test_plans, {
      :test_plans => [:index, :destroy, :bulk_delete, :show_context_menu, :list_context_menu],
    }

    # Project-level catalogue management (test environments, suites and custom
    # execution statuses).
    permission :manage_testcase_settings, {
      :test_environments => [:index, :create, :edit, :update, :destroy],
      :test_suites => [:index, :create, :edit, :update, :destroy],
      :test_execution_statuses => [:index, :create, :edit, :update, :destroy],
    }

    permission :view_test_case_executions, {
      :test_cases => [:index, :show],
      :test_plans => [:index, :show],
      :test_case_executions => [:index, :show],
    }, read: true
    permission :add_test_case_executions, {
      :test_cases => [:index, :show],
      :test_plans => [:index, :show],
      :test_case_executions => [:index, :show, :new, :create, :imports, :import_template],
    }
    permission :edit_test_case_executions, {
      :test_cases => [:index, :show],
      :test_plans => [:index, :show],
      :test_case_executions => [:index, :show, :edit, :update, :update_status, :bulk_edit, :bulk_update, :list_context_menu],
    }
    permission :delete_test_case_executions, {
      :test_case_executions => [:index, :destroy, :bulk_delete, :list_context_menu],
    }
  end

  menu :project_menu,
       :testcase_management,
       {:controller => 'test_cases', :action => 'index', :caption => :label_testcase_management},
       :param => :project_id

  settings partial: "settings/testcase_management",
           default: {
             "test_cases_export_limit" => 10000,
             "test_plans_export_limit" => 10000,
             "test_case_executions_export_limit" => 100000,
             # Comma separated tracker ids that show the test executions block on
             # the issue page; empty means "all trackers".
             "issue_tab_trackers" => "",
             # When copying an issue, duplicate the test executions linked to it
             # (reset to the default status). Opt-in.
             "copy_executions_on_issue_copy" => "0",
           }
end

# Redmine::PluginLoader runs every plugin's init.rb inside
# Rails.application.config.to_prepare, so this code is re-applied on each
# reload. Do not wrap it in another to_prepare block: callbacks registered
# while a prepare pass is running are not executed until the next one.
unless Project.included_modules.include?(TestCaseManagement::ProjectPatch)
  Project.include(TestCaseManagement::ProjectPatch)
end

unless QueriesController.included_modules.include?(TestCaseManagement::QueriesControllerPatch)
  QueriesController.include(TestCaseManagement::QueriesControllerPatch)
end

# TestCase / TestCaseExecution declare acts_as_attachable. Registering them
# is required for the core attachment routes to resolve for these objects.
Redmine::Plugin.find(:redmine_testcase_management).attachment_object_type(TestCase, TestCaseExecution)

# Referencing the constant loads the view listener (lib/test_case_management/hooks.rb);
# hook listeners are registered when the class inherits from Redmine::Hook::ViewListener.
TestCaseManagement::Hooks.instance

# Global search providers. Redmine resolves the search type back to a model
# class (test_cases -> TestCase), so the names must stay plural.
Redmine::Search.register :test_cases
Redmine::Search.register :test_plans

# Export formats offered by the list views. PDF/CSV are registered by Rails,
# Excel and RTF are not, and Rails refuses to respond to an unregistered format.
{
  "application/vnd.ms-excel" => :xls,
  "application/rtf" => :rtf
}.each do |type, extension|
  Mime::Type.register(type, extension) unless Mime::Type.lookup_by_extension(extension)
end

Rails.application.config.to_prepare do
  if defined?(CustomFieldsHelper::CUSTOM_FIELDS_TABS)
    [
      { name: 'TestCaseCustomField', partial: 'custom_fields/index', label: :label_test_cases },
      { name: 'TestPlanCustomField', partial: 'custom_fields/index', label: :label_test_plans },
      { name: 'TestCaseExecutionCustomField', partial: 'custom_fields/index', label: :label_test_case_executions }
    ].each do |tab|
      CustomFieldsHelper::CUSTOM_FIELDS_TABS << tab unless CustomFieldsHelper::CUSTOM_FIELDS_TABS.any? { |t| t[:name] == tab[:name] }
    end
  end
end
