require File.expand_path('../../test_helper', __FILE__)

class JUnitIngestTest < Redmine::ApiTest::Base
  fixtures :projects, :users, :roles, :members, :member_roles, :enabled_modules,
           :test_plans, :test_cases, :test_case_executions, :test_plan_cases,
           :test_execution_statuses

  def setup
    super
    activate_module_for_projects
    @test_case = test_cases(:test_cases_002)
  end

  def junit_xml(run_id: 'build-1', failures: true)
    <<~XML
      <?xml version="1.0" encoding="UTF-8"?>
      <testsuites id="#{run_id}" name="CI" plan_id="#{test_plans(:test_plans_002).id}">
        <testsuite name="smoke" tests="2">
          <testcase name="#{@test_case.name}" classname="Smoke" time="0.5"/>
          <testcase name="Does not exist" classname="Smoke" time="0.2">
            #{failures ? '<failure message="boom">stack</failure>' : ''}
          </testcase>
        </testsuite>
      </testsuites>
    XML
  end

  def test_ingest_creates_executions_for_matching_test_cases
    assert_difference 'TestCaseExecution.count', 1 do
      post '/projects/subproject1/test_case_executions/ingest',
           :params => junit_xml,
           :headers => credentials('admin').merge('CONTENT_TYPE' => 'application/xml')
    end
    assert_response :success
    json = JSON.parse(response.body)
    assert_equal 1, json['created']
    assert_equal 1, json['unmatched_count']
    assert_equal 'Does not exist', json['unmatched'].first

    execution = TestCaseExecution.order(:id).last
    assert_equal @test_case.id, execution.test_case_id
    assert_equal 'passed', execution.status.key
    assert_equal 'junit', execution.automation_source
    assert_equal 'build-1', execution.external_run_id
  end

  def test_ingest_existing_run_updates_instead_of_duplicating
    headers = credentials('admin').merge('CONTENT_TYPE' => 'application/xml')
    post '/projects/subproject1/test_case_executions/ingest', :params => junit_xml, :headers => headers
    assert_response :success

    assert_no_difference 'TestCaseExecution.count' do
      post '/projects/subproject1/test_case_executions/ingest', :params => junit_xml, :headers => headers
    end
    assert_equal 1, JSON.parse(response.body)['updated']
  end

  def test_ingest_requires_a_payload
    post '/projects/subproject1/test_case_executions/ingest',
         :params => '', :headers => credentials('admin').merge('CONTENT_TYPE' => 'application/xml')
    assert_response :unprocessable_entity
    assert JSON.parse(response.body)['errors'].any?
  end

  def test_ingest_rejects_invalid_xml
    post '/projects/subproject1/test_case_executions/ingest',
         :params => { :junit => '<testsuites><oops>' },
         :headers => credentials('admin')
    assert_response :unprocessable_entity
  end

  def test_ingest_requires_permission
    post '/projects/subproject1/test_case_executions/ingest',
         :params => junit_xml, :headers => credentials('jsmith').merge('CONTENT_TYPE' => 'application/xml')
    assert_response :forbidden
  end
end
