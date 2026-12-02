# v2.0.0

## Release v2.0.0

Redmine 7.0 / Rails 8.1 compatibility release.

### Added

* `requires_redmine version_or_higher: '7.0'`.
* JSON REST API for test cases (`TestCasesApiController`): list, show, create with nested
  steps, update and delete, using Redmine's standard API-key/basic authentication and
  status semantics (401/403/422/201/204).
* JSON REST API for test plans (`TestPlansApiController`) and test case executions
  (`TestCaseExecutionsApiController`) with the same conventions, plus paginated list
  responses (`limit`, `offset`, `total_count`).
* CSV import templates (`/projects/:project_id/{test_cases,test_plans,test_case_executions}/import_template`)
  that emit the localized labels Redmine's import wizard auto-maps, so imports need no manual
  column mapping.
* Print-optimised, standalone views for test cases and test plans
  (`/projects/:project_id/{test_cases,test_plans}/:id/print`) plus a *Print* action link.
* Issue integration hook: the issue detail page lists the test case executions that reference
  the issue as their defect issue (`view_issues_show_description_bottom`).
* Execution API accepts CI metadata (`automation_source`, `external_run_id`, `build_url`,
  `duration_seconds`) so pipelines can push results directly.
* Excel (`.xls`), PDF (`.pdf`) and RTF (`.rtf`) exports for test cases, test plans and test case
  executions, alongside the existing CSV export, with links in each list header. Implemented
  without new gem dependencies: SpreadsheetML 2003 for Excel, Redmine's `rbpdf` for PDF and a
  Unicode-safe RTF writer.
* Simplified Chinese (`zh`) locale, and the Japanese locale is completed (the new export, print
  and validation keys were missing).
* Project catalogues with their own management pages: test environments, test suites (parent/child)
  and project-defined execution statuses, plus the new `manage_testcase_settings` permission. The
  migration backfills environments from the existing free-text values.
* JUnit XML ingestion (`POST /projects/:id/test_case_executions/ingest`) with idempotent run ids,
  name- or id-based matching and payload limits.
* `.xlsx` uploads in the import wizard (rubyzip + Nokogiri, no new dependency).
* JS-free stacked status charts on both statistics pages.
* Setting to limit the issue-page executions block to specific trackers.
* My Page block `testcase_assigned_to_me` listing the current user's test cases with their
  latest execution status.
* Opt-in `copy_executions_on_issue_copy` setting: copying an issue duplicates its linked test
  executions, reset to the default status.
* Change history for test cases, test plans and test case executions: new `testcase_audits`
  table (reversible migration), old/new value capture with user and timestamp, and dedicated
  history pages per record linked from the action menus.
* Global search: `test_cases` and `test_plans` providers registered with
  `Redmine::Search.register`, both models marked `acts_as_searchable` / `acts_as_event`, so search
  results honour project visibility and permissions and render like other Redmine results.
* `TestCase` and `TestCaseExecution` are registered as attachment object types
  (`attachment_object_type`), so attachment routes work without patching Redmine core.
* Migration `20261201000001_make_foreign_keys_deferrable.rb` re-creates the plugin's foreign
  keys as `DEFERRABLE`; the migration is reversible.

### Security

* Test-case step attributes are whitelisted through `test_case_params` instead of
  `permit!`, closing a mass-assignment hole on nested step attributes.
* Unexpected controller errors are logged with plugin context instead of being swallowed by
  bare `rescue` clauses; unknown user ids return 422 instead of a 500.

### Changed

* Patches are applied from `Rails.application.config.to_prepare` instead of at load time.
* Project menu caption is localized (`:label_testcase_management`) instead of a hard-coded
  English string.
* Test assertions no longer depend on unrelated markup added by other plugins
  (`div#content a[href]`, link selection by `href`).
* Test harness uses the Rails 8.1 fixture API (`fixture_paths`) and loads plugin fixtures
  from the plugin directory, so fixtures no longer need to be copied into Redmine core.
* README rewritten for installation, uninstallation, tables and test setup.

### Removed

* `ApplicationRecord` fallback shim for Redmine < 6 and all `require_dependency` calls.

### Fixed

* `Project.find(:identifier => ...)` (Rails 2/3 syntax) in `ApplicationsHelper#find_project`.
* Fixture loading order and foreign key violations in the test suite.
* All migrations are reversible: `redmine:plugins:migrate NAME=redmine_testcase_management VERSION=0`
  now uninstalls the plugin without manual SQL. Explicit `up`/`down` were added to
  `20220329000001_remove_scheduled_date_from_test_cases`, `20220314000002_remove_test_projects`
  and `20220322000001_add_test_plans_ref_to_test_cases`, and the final rollback step purges
  plugin settings, enabled project modules, saved queries, plugin attachments and the
  plugin permissions stored on roles.

# v1.6.2

## Release v1.6.2 - 2022/12/20

### Miscellaneous

* Update plugin information about url and author_url
  promotion page should be shown as url.

# v1.6.1

## Release v1.6.1 - 2022/12/20

### Bug fixes

* Fixed db:migration error when using MariaDB/MySQL. MR#78
* Fix 500 error when this plugin is deployed for MariaDB/MySQL.
  This is just a workaround not to crash. Thus, it doesn't mean that this plugin supports MariaDB/MySQL. Note that MariaDB/MySQL support is still work-in-progress. See #8 about details.

### Miscellaneous

* doc: Describe supported database explicitly.
* doc: Describe the procedure how to uninstall this plugin.

# v1.6.0

## Release v1.6.0 - 2022/08/09

### Improvements

* test plan/test case/test case execution: Improved to display text in left align and not to omit content. MR#76
  * test plan: Changed not to omit text case name in test plan's details.
  * test case: Changed not to omit content of test case, scenario and expected columns.
  * test case execution: Changed not to omit content of test case, scenario and expected columns.

### Bug fixes

* test plan/test case/test case execution: Fixed a bug that saving causes 500 error again.
  It was caused when the specific Redmine plugin was used with this plugin. (For example, Redmine Drive) MR#77

# v1.5.0

## Release v1.5.0 - 2022/07/20

### Improvements

* test case: Added checkbox to update existing test cases. In the previous version, if test case matches existing test case name,
 always import data as a existing test case. In this release, you can switch import mode. (By default, import as a new test case) MR#74

### Bug fixes

* Fixed a bug that saving query causes 500 error. It was caused by conflicting with other plugins (such as redmine dmsf, for example). MR#73
* test case: Fixed a missing translation for test case name in editing test case form. MR#75

### Miscellaneous

* doc: Updated CSV import specification

# v1.4.0

## Release v1.4.0 - 2022/07/05

### Improvements

* test case execution: Changed to show only date in list of test case executions for consistency. MR#62
* test case: Changed default columns in test case list. MR#63
* test case: Unified to more meaningful translation for test case label MR#64
* test plan/test case: Supported to allow overriding existing test plan/test case. MR#67,MR#68
* test case execution: Supported to specify test plan name or test case name when importing CSV. MR#71
* test case execution: Changed to export test plan name or test case name instead of id when exporting CSV. MR#72

### Bug fixes

* test case: Fixed a bug that redirect to test cases list fails when test plan is not associated with 
test case for bulk updating operation. MR#61
* test case: Fixed 500 redirect error when editing or deleting test case query. MR#65
* test case execution: Fixed to show missing statistics in sidebar. MR#66
* test plan: Fixed a bug that existing associated test cases are not reset when importing CSV with target test case id was specified. MR#70

### Miscellaneous

* doc: Added CSV import specification

# v1.3.0

## Release v1.3.0 - 2022/06/08

### Improvements

* test plan/test case: Supported to create and continue test plan/test case.

### Bug fixes

* test case: Fixed a bug that inconsistent test plan and test case
  association data cause a 500 error. This bug occurs when the following conditions are met:
  a) test_case has latest result and latest execution date
  b) there is no association with test plan and such a test case
* test plan/test case/test case execution: Fixed a bug that import button is not shown.
  This was a regression of v1.2.0.

### Miscellaneous

* doc: Described how to start a development environment

# v1.2.0

## Release v1.2.0 - 2022/05/31

In this release, permissions are re-designed.
As redmine:plugins:migrate doesn't auto migrate existing permissions,
configure roles for testcase management again.

### Improvements

* test case: Expanded scenario and expected textarea editable rows.
* test case: Changed environment input field to optional.
* test case execution: Supported to fill in issue template. MR#36
* test case: Tweaked layout for Zenmine theme.
  There was a broken floating layout issue with it. MR#35
* test case execution: Changed to show scenario and expected when editing test case. MR#38
* test case execution: Supported to filter with scenario and expected. MR#39
* test case: Supported to import with test plan CSV.
  It makes easy to import modified version of exported test case CSV. MR#41
* test case execution: Added missing filter items (test plan, test case) MR#42
* test case: Supported to filter with latest execution date/latest result. MR#46
* Translated labels for module permissions.
* test plan: Tweaked list of related test case layout in a table and
  supported bulk operations via context menu. MR#47, MR#50, MR#51, MR#52, MR#56
* Revised testcase management permissions.
  Instead of Test Cases, Test Plans, Test Case Executions, Import Test
  Cases, Import Test Plans, Import Test Case Executions, existing permissions are unified into 12 permissions.
  New permissions are: View Test Cases, Add Test Cases, Edit Test Cases, Delete Test Cases,
  View Test Plans, Add Test Plans, Edit Test Plans, Delete Test Plans,
  View Test Case Executions, Add Test Case Executions, Edit Test Case Executions, Delete Test Case Executions.
* test case: Supported bulk operations via context menu in test case list. MR#53
* test case execution: Supported bulk operations via context menu in test case execution list. MR#54
* Supported to make the "testcase management" tab highlight when it was selected.

### Bug fixes

* test case: Show newline correctly in scenario, expected fields in list.
* test case: Fixed a bug that CSV export with execution date. MR#40
* test case execution: Fixed a bug that back link navigate to list of test plan when it raised error.
  It should be linked to list of test case execution. MR#43
* Fixed a bug that non project members was listed in select options.
* Fixed a bug that "testcase management" tab was shown even though the module was deactivated for the project.
* test plan: Fixed a bug that open/closed filter causes a error. MR#44
* test case execution: Fixed a bug that empty result will be imported as "Failure" status. MR#48

### Miscellaneous

* Changed to be Redmine 4.2 ready.
* Described non supported version (4.1.0 or later is required, but not 5.0 ready)

# v1.1.0

## Release v1.1.0 - 2022/04/22

### Improvements

* test plan: Improved rendering performance to show Test Plan. #1
  Showing Test Cases associated to the Test Plan will be paginated.

### Bug fixes

* import: Fixed a bug that import fails because of detecting correct issue
* test case execution: Fixed a bug that Test Case Execution's execution date is not mandatory. #4, MR#29
* test plan stats: Fixed a bug that test case execution is counted wrongly (duplicated) #3, MR#30
* test case stats: Fixed a bug that test case execution is counted wrongly (duplicated) #3, MR#31
* Fixed a bug that issue_visibility=default is not handled correctly.
  There was a case that user can't be assigned for private project. MR#34
* test case: Fixed a bug that latest execution date is not fetched
  correctly when there are same execution date. MR#32
* CI: Fixed a bug that CI is fragile because of undetermined execution order.
* test case execution: Fixed a bug that assigned user is not shown when editing data. MR#33

# v1.0.0

## Release v1.0.0 - 2022/04/14

* Initial release
