module TestCaseManagement
  # Core calls these after saving/updating a query; without the query id the
  # plugin would drop the filters the user just saved and show the plain list.
  module QueriesControllerPatch
    def redirect_to_test_case_query(options)
      redirect_to project_test_cases_path(:project_id => @project, :query_id => options[:query_id])
    end

    def redirect_to_test_plan_query(options)
      redirect_to project_test_plans_path(:project_id => @project, :query_id => options[:query_id])
    end

    def redirect_to_test_case_execution_query(options)
      redirect_to project_test_case_executions_path(:project_id => @project, :query_id => options[:query_id])
    end
  end
end
