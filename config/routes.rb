# Plugin's routes
# See: http://guides.rubyonrails.org/routing.html

Rails.application.routes.draw do |map|
  resources :projects do
    # Project-level catalogues (test case environments, suites and execution
    # statuses), managed through the plugin's settings pages.
    resources :test_environments, :only => [:index, :create, :edit, :update, :destroy]
    resources :test_suites, :only => [:index, :create, :edit, :update, :destroy]
    resources :test_execution_statuses, :only => [:index, :create, :edit, :update, :destroy]

    # Dedicated change-history pages (test case, test plan, execution).
    get 'test_cases/:id/history', :to => 'testcase_audits#show', :as => 'test_case_history',
        :defaults => { :type => 'test_case' }
    get 'test_plans/:id/history', :to => 'testcase_audits#show', :as => 'test_plan_history',
        :defaults => { :type => 'test_plan' }
    get 'test_case_executions/:id/history', :to => 'testcase_audits#show',
        :as => 'test_case_execution_history', :defaults => { :type => 'test_case_execution' }

    get 'test_cases/auto_complete', to: 'test_cases#auto_complete', as: 'auto_complete_test_cases'
    get 'test_cases/import_template', to: 'test_cases#import_template', as: 'import_template_test_cases'

    get 'test_plans/statistics', to: 'test_plans#statistics', as: 'test_plan_statistics'
    get 'test_plans/import_template', to: 'test_plans#import_template', as: 'import_template_test_plans'
    get 'test_cases/statistics', to: 'test_cases#statistics', as: 'test_case_statistics'

    match 'test_cases/context_menu', :to => 'test_cases#list_context_menu', :as => :test_case_list_context_menu, :via => [:get, :post]
    # JSON API for test_cases (test_cases_api). The format is part of the path so that
    # HTML requests keep going to the regular controllers.
    get    'test_cases.:format',     :to => 'test_cases_api#index',   :constraints => { :format => 'json' }
    post   'test_cases.:format',     :to => 'test_cases_api#create',  :constraints => { :format => 'json' }
    get    'test_cases/:id.:format', :to => 'test_cases_api#show',    :constraints => { :format => 'json' }
    match  'test_cases/:id.:format', :to => 'test_cases_api#update',  :via => [:put, :patch], :constraints => { :format => 'json' }
    delete 'test_cases/:id.:format', :to => 'test_cases_api#destroy', :constraints => { :format => 'json' }

    resources :test_cases do
      resources :test_case_executions
      collection do
        get 'bulk_edit'
        post 'bulk_update'
        delete 'bulk_delete'
      end
      member do
        get 'print'
      end
      #match 'context_menu', :to => 'test_cases#show_context_menu', :as => :show_context_menu, :via => [:get, :post]
    end

    match 'test_plans/context_menu', :to => 'test_plans#list_context_menu', :as => :test_plan_list_context_menu, :via => [:get, :post]
    # JSON API for test_plans (test_plans_api). The format is part of the path so that
    # HTML requests keep going to the regular controllers.
    get    'test_plans.:format',     :to => 'test_plans_api#index',   :constraints => { :format => 'json' }
    post   'test_plans.:format',     :to => 'test_plans_api#create',  :constraints => { :format => 'json' }
    get    'test_plans/:id.:format', :to => 'test_plans_api#show',    :constraints => { :format => 'json' }
    match  'test_plans/:id.:format', :to => 'test_plans_api#update',  :via => [:put, :patch], :constraints => { :format => 'json' }
    delete 'test_plans/:id.:format', :to => 'test_plans_api#destroy', :constraints => { :format => 'json' }

    resources :test_plans do
      resources :test_cases do
        resources :test_case_executions
      end

      resources :test_case_executions

      member do
        get 'print'
        post 'assign_test_case', to: 'test_plans#assign_test_case'
        delete 'assign_test_case/:test_case_id', to: 'test_plans#unassign_test_case'
        delete 'assign_test_case', to: 'test_plans#unassign_test_case'
        post 'reorder', to: 'test_plans#reorder'
        post 'copy', to: 'test_plans#copy'
      end

      # Quick per-case status update from the plan dashboard.
      post 'test_plan_cases/:test_plan_case_id/status', to: 'test_case_executions#update_status',
           as: :update_plan_case_status

      match 'context_menu', :to => 'test_plans#show_context_menu', :as => :show_context_menu, :via => [:get, :post]
      collection do
        get 'bulk_edit'
        post 'bulk_update'
        delete 'bulk_delete'
      end
    end

    get 'test_case_executions/import_template', to: 'test_case_executions#import_template',
        as: 'import_template_test_case_executions'

    # JUnit XML ingestion (TestCaseExecutionsApiController#ingest).
    post 'test_case_executions/ingest', :to => 'test_case_executions_api#ingest'

    # JSON API for test_case_executions (test_case_executions_api). The format is part of the path so that
    # HTML requests keep going to the regular controllers.
    get    'test_case_executions.:format',     :to => 'test_case_executions_api#index',   :constraints => { :format => 'json' }
    post   'test_case_executions.:format',     :to => 'test_case_executions_api#create',  :constraints => { :format => 'json' }
    get    'test_case_executions/:id.:format', :to => 'test_case_executions_api#show',    :constraints => { :format => 'json' }
    match  'test_case_executions/:id.:format', :to => 'test_case_executions_api#update',  :via => [:put, :patch], :constraints => { :format => 'json' }
    delete 'test_case_executions/:id.:format', :to => 'test_case_executions_api#destroy', :constraints => { :format => 'json' }

    match 'test_case_executions/context_menu', :to => 'test_case_executions#list_context_menu', :as => :test_case_execution_list_context_menu, :via => [:get, :post]
    resources :test_case_executions do
      collection do
        get 'bulk_edit'
        post 'bulk_update'
        delete 'bulk_delete'
      end
    end
  end

  get 'projects/:project_id/test_cases/imports/new',
      :to => 'imports#new',
      :defaults => {:type => 'TestCaseImport'},
      :as => 'new_test_cases_import'

  get 'projects/:project_id/test_plans/imports/new',
      :to => 'imports#new',
      :defaults => {:type => 'TestPlanImport'},
      :as => 'new_test_plans_import'

  get 'projects/:project_id/test_case_executions/imports/new',
      :to => 'imports#new',
      :defaults => {:type => 'TestCaseExecutionImport'},
      :as => 'new_test_case_executions_import'
end
