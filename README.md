# Redmine Testcase Management

[![License: GPL v2+](https://img.shields.io/badge/license-GPL--2.0--or--later-blue.svg)](COPYING)
[![Redmine](https://img.shields.io/badge/Redmine-7.0%2B-darkred.svg)](https://www.redmine.org)
[![Rails](https://img.shields.io/badge/Rails-8.1-lightgrey.svg)](https://rubyonrails.org)
[![Ruby](https://img.shields.io/badge/Ruby-3.3%2B-CC342D.svg)](https://www.ruby-lang.org)
[![PostgreSQL](https://img.shields.io/badge/PostgreSQL-12%2B-336791.svg)](https://www.postgresql.org)

Test plans, test cases, steps and execution results for Redmine: authoring, execution tracking,
change history, automation ingestion and reporting — production-grade for Redmine 7.

Maintained by **Arean Narrayan** (https://github.com/Arean82).

## Contents

- [Features](#features)
- [Requirements](#requirements)
- [Install](#install)
- [Uninstall](#uninstall)
- [Upgrading](#upgrading)
- [REST API](#rest-api)
- [CSV import](#csv-import)
- [Exports](#exports)
- [Localization](#localization)
- [Catalogues: environments, suites, execution statuses](#catalogues-environments-suites-execution-statuses)
- [JUnit XML ingestion](#junit-xml-ingestion)
- [Spreadsheet import](#spreadsheet-import)
- [Charts](#charts)
- [Print view and issue integration](#print-view-and-issue-integration)
- [Global search](#global-search)
- [Change history](#change-history)
- [Settings](#settings)
- [Known limitations](#known-limitations)
- [For Developers](#for-developers)
- [Tests](#tests)
- [Quality and CI](#quality-and-ci)
- [License](#license)

## Features

* **Test plans** - plan state, owner, begin/end dates, estimated bugs, notes, copy, drag-and-drop
  ordering, statistics with stacked status charts.
* **Test cases** - structured test steps (action / expected result / test data / notes), case
  state, priority, subsystem, preconditions, environment and suite references, attachments.
* **Test executions** - six seeded statuses plus project-defined ones, quick status update,
  bulk edit, defect-issue link, automation metadata (`automation_source`, `external_run_id`,
  `build_url`, `duration_seconds`).
* **Project catalogues** - environments, suites (parent/child) and custom execution statuses,
  gated by the *Manage Test Case Settings* permission.
* **REST API** - full CRUD for test cases, test plans and executions (API key or basic auth).
* **Automation** - JUnit XML ingestion endpoint with idempotent run ids.
* **Data exchange** - CSV and XLSX import through Redmine's import wizard (with downloadable
  templates) and CSV / Excel / PDF / RTF exports of the current query.
* **Collaboration** - dedicated change-history pages, issue-page execution block, My Page block,
  Redmine global search providers.
* **Localisation** - English, Japanese and Simplified Chinese.

## Requirements

* Redmine 7.0 or later
* Ruby 3.3 or later
* PostgreSQL 12 or later (MySQL and MariaDB are not supported, see *Known limitations*)

## Install

The directory name must be `redmine_testcase_management`, because it is the plugin id.

```console
$ cd /path/to/redmine/plugins
$ git clone <this repository> redmine_testcase_management
$ cd ..
$ bundle install
$ RAILS_ENV=production bin/rails redmine:plugins:migrate NAME=redmine_testcase_management
```

The environment must be set **before** the command. Rails ignores a trailing
`RAILS_ENV=production` argument and would run the task in the default (development)
environment.

Restart Redmine afterwards (`touch tmp/restart.txt`, or restart your application server),
enable the "Test case management" module for each project that uses it, and grant the plugin
permissions to the appropriate roles (see Settings).

### Troubleshooting

If the task aborts with `Gem::LoadError: listen is not part of the bundle`, the command ran
in the development environment while the bundle was installed with the `development` and
`test` groups excluded (for example `BUNDLE_WITHOUT: "development:test"` in
`.bundle/config`). Either run the task with `RAILS_ENV=production` (as above), which does not
need those groups, or install the development group first:

```console
$ bundle config set --local without test
$ bundle install
```

The plugin ships no Gemfile, so `bundle install` only re-resolves Redmine's own bundle and no
extra gems are required on a new machine.

### Tables created by the migrations

| Table | Purpose |
| --- | --- |
| `test_plans` | test plans (state, owner, schedule, notes) |
| `test_plan_cases` | test cases assigned to a plan, with a snapshot of the case |
| `test_cases` | test cases (name, scenario, expected result, environment) |
| `test_case_steps` | ordered steps of a test case |
| `test_case_executions` | execution results per plan case (status, executor, comment, defect issue) |
| `test_execution_statuses` | canonical execution statuses, seeded by the migration |

## Uninstall

Use the standard Redmine rollback, which reverts every plugin migration to version 0:

```console
$ RAILS_ENV=production bin/rails redmine:plugins:migrate NAME=redmine_testcase_management VERSION=0
```

This drops the plugin tables, deletes its migration records, and also purges the data that
lives outside those tables: plugin settings, enabled project modules, saved test case
queries, plugin attachments and the plugin permissions stored on roles.

Then delete the plugin directory and restart Redmine:

```console
$ rm -rf plugins/redmine_testcase_management
$ touch tmp/restart.txt
```

Verified end to end: after the rollback there are no `test_*` tables and no
`*-redmine_testcase_management` migration rows left, and re-running the install recreates the full
schema including the six seeded execution statuses.

## Upgrading

```console
$ cd /path/to/redmine
$ RAILS_ENV=production bin/rails redmine:plugins:migrate NAME=redmine_testcase_management
$ touch tmp/restart.txt
```

Migrations are additive and reversible; nothing has to be copied by hand.

## REST API

Test cases, test plans and test case executions can be managed over Redmine's standard JSON
API (enable *Administration → Settings → API* first). Authentication is the usual Redmine REST
authentication: an API key (`?key=...`, or the `X-Redmine-API-Key` header) or HTTP basic auth.

| Method | Path | Purpose |
| --- | --- | --- |
| GET | `/projects/:project_id/test_cases.json` | list (`limit`, `offset`) |
| POST | `/projects/:project_id/test_cases.json` | create (accepts nested `test_case_steps_attributes`) |
| GET | `/projects/:project_id/test_cases/:id.json` | show |
| PATCH/PUT | `/projects/:project_id/test_cases/:id.json` | update |
| DELETE | `/projects/:project_id/test_cases/:id.json` | delete |
| GET | `/projects/:project_id/test_plans.json` | list (`limit`, `offset`) |
| POST | `/projects/:project_id/test_plans.json` | create |
| GET | `/projects/:project_id/test_plans/:id.json` | show |
| PATCH/PUT | `/projects/:project_id/test_plans/:id.json` | update |
| DELETE | `/projects/:project_id/test_plans/:id.json` | delete |
| GET | `/projects/:project_id/test_case_executions.json` | list (`limit`, `offset`) |
| POST | `/projects/:project_id/test_case_executions.json` | create |
| GET | `/projects/:project_id/test_case_executions/:id.json` | show |
| PATCH/PUT | `/projects/:project_id/test_case_executions/:id.json` | update |
| DELETE | `/projects/:project_id/test_case_executions/:id.json` | delete |

Responses: `401` without credentials, `403` without permission, `404` when the record does not
belong to the project, `422` with an `errors` array on validation failure, `201` + `Location` on
create, `204` on delete. List responses are paginated and include `total_count`, `offset` and
`limit` (default limit 100, maximum 500).

Writable attributes follow the project module permissions: a plan requires `name` (`plan_state`,
`notes`, `user_id`, `begin_date`, `end_date`, `estimated_bug` are optional); an execution requires
`test_plan_id`, `test_case_id`, `status_id` and `execution_date` (`executor_id` defaults to the
calling user; `comment` and `defect_issue_id` are optional).

Executions additionally accept CI metadata — `automation_source`, `external_run_id`, `build_url`
and `duration_seconds` — so an automated pipeline can push its results (and the link back to the
build) without any extra integration:

```console
$ curl -X POST -H "X-Redmine-API-Key: $KEY" -H "Content-Type: application/json" \
       -d '{"test_case_execution":{"test_plan_id":3,"test_case_id":12,"status_id":5,
            "execution_date":"2024-05-01","automation_source":"jenkins",
            "external_run_id":"build-42","build_url":"https://ci.example.com/job/42",
            "duration_seconds":12}}' \
       https://redmine.example.com/projects/demo/test_case_executions.json
```

```console
$ curl -H "X-Redmine-API-Key: $KEY" \
       https://redmine.example.com/projects/demo/test_cases.json

$ curl -X POST -H "X-Redmine-API-Key: $KEY" -H "Content-Type: application/json" \
       -d '{"test_case_execution":{"test_plan_id":3,"test_case_id":12,"status_id":3,"execution_date":"2024-05-01"}}' \
       https://redmine.example.com/projects/demo/test_case_executions.json
```

## CSV import

Each entity is imported through Redmine's own import wizard (*Import* link on the list page),
which handles encoding detection, column mapping, preview and error reporting. To make the
mapping step a one-click operation, download the header template for the entity you are
importing:

| Template | Path |
| --- | --- |
| Test cases | `/projects/:project_id/test_cases/import_template` |
| Test plans | `/projects/:project_id/test_plans/import_template` |
| Test case executions | `/projects/:project_id/test_case_executions/import_template` |

The downloaded file contains exactly the column labels the wizard auto-maps, so filling in the
rows and uploading the file requires no manual mapping. Templates require the corresponding
*Add …* permission.

## Exports

Every list view (test cases, test plans, test case executions) exports the *current query result*
with its columns and filters applied:

| Format | Request | Notes |
| --- | --- | --- |
| CSV | `…​.csv` | encoding and separator selectable from the export dialog |
| Excel | `…​.xls` | SpreadsheetML 2003 workbook, opens in Excel/LibreOffice/Numbers, no gem required |
| PDF | `…​.pdf` | built with Redmine's own `rbpdf`, landscape A4, uses the locale's PDF font (CJK included) |
| RTF | `…​.rtf` | tabular RTF with Unicode escapes, opens in Word/LibreOffice/Pages |

The export links live next to the *CSV* link in each list header. Each export is capped by the
matching `*_export_limit` setting (see *Settings*).

## Localization

The plugin ships its own translations, following Redmine's plugin convention: YAML files under
`config/locales/` that contain only this plugin's keys. Redmine adds every plugin's locale files
to `I18n.load_path` automatically, so nothing has to be registered, and any language that exists
in Redmine core can be used (Rails rejects unregistered locales).

Available: `en` (reference), `ja`, `zh`. Missing keys fall back to English
(`config.i18n.fallbacks`). To add a language, copy `config/locales/en.yml` to
`config/locales/<code>.yml`, translate the values (keep the keys untouched) and restart Redmine.

## Catalogues: environments, suites, execution statuses

Projects maintain their own catalogues under *Test Case Settings* (visible in the sidebar of the
test case pages to users with the **Manage Test Case Settings** permission):

| Catalogue | Purpose |
| --- | --- |
| Environments | reusable environment records (`test_environments`); selecting one on a test case mirrors its name into the legacy free-text column, so queries, exports and the API keep working |
| Test suites | optional parent/child grouping of test cases (`test_suites`) |
| Execution statuses | project-defined statuses next to the six seeded system statuses; the system statuses are read-only, project statuses can be renamed, recoloured, reordered and deleted (statuses still used by an execution cannot be deleted) |

The migration that introduces the catalogues backfills environments from the existing free-text
values, so nothing has to be re-entered.

## JUnit XML ingestion

CI pipelines can push a JUnit report straight into a test plan:

```console
$ curl -X POST -H "X-Redmine-API-Key: $KEY" -H "Content-Type: application/xml" \
       --data-binary @junit.xml \
       "https://redmine.example.com/projects/demo/test_case_executions/ingest?build_url=https://ci.example.com/job/42"
```

* The plan is taken from `?test_plan_id=`, or from a `plan_id` attribute on `<testsuites>`.
* Test cases are matched by `name` (case insensitive) within the project, or by an explicit
  `test_case_id` attribute on `<testcase>`.
* `<failure>` / `<error>` → *Failed*, `<skipped>` → *N/A*, otherwise *Passed*.
* The run id (`?external_run_id=` or the root `id`/`name` attribute) makes the call idempotent:
  re-posting the same run updates the existing executions instead of duplicating them.
* Limits: 5 MB payload, 5000 test cases per request. The JSON response reports `created`,
  `updated`, `unmatched` and per-record `failures`.

## Spreadsheet import

The import wizard accepts `.xlsx` files as well as CSV. The spreadsheet is read with rubyzip +
Nokogiri (both already in Redmine's bundle) and fed through the same mapping/preview/validation
pipeline, so nothing else changes.

## Charts

The two statistics pages render a JS-free stacked status bar per row plus an overall bar
(Not run / In progress / Passed / Failed / On hold / N/A), so progress is readable at a glance.

## Print view and issue integration

* Every test case and test plan has a print-optimised, chrome-free rendering at
  `/projects/:project_id/test_cases/:id/print` and
  `/projects/:project_id/test_plans/:id/print` (also linked from the *Print* action on the
  detail page). The plan sheet lists the plan's test cases; the case sheet lists its steps.
* The issue detail page shows the test case executions that reference the issue as their
  *defect issue*, so QA results are visible next to the bug report. The block requires the
  project module to be enabled and the *View Test Case Executions* permission.
* The tracker scope of that block can be limited with the `issue_tab_trackers` setting
  (comma separated tracker ids, empty = all trackers).
* With `copy_executions_on_issue_copy` enabled, copying an issue duplicates the test case
  executions that referenced the source issue, reset to the default status, so the copy carries
  its own QA record.
* A **My test cases** block is available on *My page* (block name `testcase_assigned_to_me`)
  listing the current user's test cases with their latest execution status.

## Global search

Test cases and test plans are part of Redmine's built-in search: the plugin registers the
`test_cases` and `test_plans` search providers (`Redmine::Search.register`) and marks both models
with `acts_as_searchable` / `acts_as_event`, so results are indexed on the fly, respect project and
permission visibility (`view_test_cases` / `view_test_plans`), and render with project, title and
link like issues or documents.

Searched fields: test case `name`, `scenario`, `expected`, `preconditions` (plus attachments when
the *attachments* option is selected); test plan `name` and `notes`.

> If another plugin replaces Redmine's search page (for example `redmine_full_text_search`, which
> prepends `SearchController#index` and serves results from its own index), that plugin answers the
> requests. The provider above then only feeds its type list — indexing the plugin's records into
> such an engine requires a mapper for that engine and is not part of this plugin.

## Change history

Test cases, test plans and test case executions keep a change history of their own (Redmine's
`journals` table is issue-centric, so the plugin owns the `testcase_audits` table):

* Every create/update/delete records the user, timestamp and the changed attributes with their
  old and new values (ids are resolved to names in the view). No-op updates are not recorded.
* Each record has a dedicated history page — `/projects/:project_id/test_cases/:id/history`,
  `.../test_plans/:id/history`, `.../test_case_executions/:id/history` — also linked from the
  *History* action on the detail page (last 200 entries, newest first).
* Entries are removed together with the record (a single *Deleted* entry is kept as a
  tombstone) and with the project, so nothing leaks into other projects; history writes never
  break a save — failures are logged instead.

## Settings

Enable the **Test Case Management** module in each project, then grant the plugin permissions to
the roles that need them (*Administration -> Roles*). The plugin's own permissions are the
authority - issue permissions are not required, except for the optional issue-linking features
(creating or attaching an issue from an execution still needs *Add issues*).

| Permission | Grants |
| --- | --- |
| View Test Cases | list, show, print, statistics, autocomplete |
| Add Test Cases | create, import |
| Edit Test Cases | update, bulk edit, context menu |
| Delete Test Cases | delete, bulk delete |
| View Test Plans | list, show, statistics |
| Add Test Plans | create, import, assign/unassign cases |
| Edit Test Plans | update, bulk edit, reorder, copy |
| Delete Test Plans | delete, bulk delete |
| View Test Case Executions | list, show |
| Add Test Case Executions | create, import, JUnit ingestion |
| Edit Test Case Executions | update, quick status, bulk edit |
| Delete Test Case Executions | delete, bulk delete |
| Manage Test Case Settings | environments, suites and custom execution statuses |

Plugin settings (*Administration -> Plugins -> Redmine Testcase Management -> Configure*):

| Setting | Default | Meaning |
| --- | --- | --- |
| Test cases export limit | 10000 | maximum rows per export |
| Test plans export limit | 10000 | maximum rows per export |
| Test case executions export limit | 100000 | maximum rows per export |
| Trackers for the issue-page block | *(empty = all)* | comma separated tracker ids that show the execution block on the issue page |
| Copy executions when an issue is copied | off | duplicate the issue's linked executions (reset to the default status) |

## Known limitations

* **Imports use canonical values, not localised labels.** Fixed-value columns accept the plugin's
  internal identifiers: case state `draft|active|deprecated|archived`, plan state
  `draft|ready|running|closed|archived`, execution status
  `not_run|in_progress|passed|failed|on_hold|not_applicable` (plus the legacy `Succeed` /
  `Failure` labels). Anything else is ignored (case/plan state) or stored verbatim (priority).
  Column *headers* may be localised - download the import template to get exactly what the wizard
  auto-maps.
* **Bulk edit and context menus cover the fields listed below.** Anything else has to be edited
  per record.

  | Screen | Bulk edit | Context menu |
  | --- | --- | --- |
  | Test plans | owner, plan state, source plan, begin date, end date | edit, assign owner, change plan state, delete |
  | Test cases inside a plan | environment, owner, case state, priority | edit, assign owner, unassign |
  | Test cases | environment, owner, case state, priority | edit, assign owner, delete |
  | Test executions | status, executor, execution date | edit, assign executor, change status, delete |

* **PostgreSQL only.** The migrations use deferrable foreign keys and the plugin is tested against
  PostgreSQL; MySQL/MariaDB are not supported.
* **Custom fields are not supported** on test plans, test cases or executions.
* **Test steps are plain text.** Inline images/screenshots can be attached to the test case or the
  execution, not to an individual step.
* **Issue-page block** shows at most 50 linked executions per issue.
* **Global search** delivers results through Redmine's built-in search. If another plugin replaces
  the search page (for example `redmine_full_text_search`), that plugin answers the request and
  indexes the data itself.
* **AI test-case generation is not included.** The REST API and the JUnit endpoint are the
  integration points for external tooling.

## For Developers

Requirements: Ruby 3.3+, PostgreSQL and a Redmine 7.0-stable checkout. No docker-compose harness
ships with the plugin any more (the SQLite/PostgreSQL example configs and `dev/` scripts were
removed in 2.0.0).

```console
$ git clone --depth 1 --branch 7.0-stable https://github.com/redmine/redmine.git redmine
$ git clone https://github.com/Arean82/redmine_testcase_management.git \
    redmine/plugins/redmine_testcase_management
$ cd redmine
$ cat > config/database.yml <<'YAML'
production:
  adapter: postgresql
  database: redmine
  host: localhost
  username: redmine
  password: redmine
test:
  adapter: postgresql
  database: redmine_test
  host: localhost
  username: redmine
  password: redmine
YAML
$ bundle install
$ RAILS_ENV=production bin/rails db:create db:migrate
$ RAILS_ENV=production bin/rails redmine:load_default_data REDMINE_LANG=en
$ RAILS_ENV=production bin/rails redmine:plugins:migrate NAME=redmine_testcase_management
```

Run the suite — PostgreSQL must be reachable, and Chrome/geckodriver installed for the system
tests:

```console
$ RAILS_ENV=test bin/rails db:test:prepare
$ RAILS_ENV=test bin/rails redmine:plugins:test NAME=redmine_testcase_management
$ bundle exec rubocop --config plugins/redmine_testcase_management/.rubocop.yml \
    'plugins/redmine_testcase_management/app/**/*.rb' \
    'plugins/redmine_testcase_management/lib/**/*.rb' \
    plugins/redmine_testcase_management/init.rb
```

All tests should pass. If you see failures, please open an issue with the failing test output.

## Tests

The plugin's fixtures live in `test/fixtures/` and are loaded from there, so nothing has to
be copied into Redmine's own `test/fixtures` directory.

```console
$ cd /path/to/redmine
$ bundle exec rake redmine:plugins:test NAME=redmine_testcase_management
```

If the Redmine bundle was installed with `BUNDLE_WITHOUT` excluding `development`/`test`
(for example `/path/to/redmine/.bundle/config`), override it for the test run with
`BUNDLE_WITHOUT=""` or a separate `BUNDLE_APP_CONFIG` directory.

Functional tests require the same database extensions as Redmine's full text search plugin
(`pgroonga`). Without them the FTS triggers reference missing `fts_targets_default`
partitions and controller tests fail while cleaning up, independently of this plugin.

## Quality and CI

* Every migration is reversible; the workflow verifies the standard uninstall
  (`redmine:plugins:migrate NAME=redmine_testcase_management VERSION=0`) leaves no tables and no
  migration rows behind.
* **Tests** (`.github/workflows/tests.yml`) runs the plugin suite against a clean
  `redmine/redmine` `7.0-stable` checkout with PostgreSQL, then runs the uninstall check.
* **Linters** (`.github/workflows/linters.yml`) runs RuboCop's `Lint` and `Security`
  departments over `app/`, `lib/` and `init.rb` using the plugin's `.rubocop.yml`.
* Locally:
  ```console
  $ bundle exec rake redmine:plugins:test NAME=redmine_testcase_management
  $ bundle exec rubocop --config .rubocop.yml 'app/**/*.rb' 'lib/**/*.rb' init.rb
  ```
  The explicit `--config` keeps RuboCop from merging in the host application's configuration,
  which excludes `plugins/` from its own run.

## License

GPL v2 or later. (same as Redmine)
