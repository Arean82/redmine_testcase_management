# Redmine Testcase Management — User Manual

## 1. Initial Setup (Administrators)

### 1.1 Enable Module on a Project
1. Open your project → **Settings** → **Modules**.
2. Check **Testcase management** and click **Save**.
3. The **Test cases**, **Test plans**, and **Executions** tabs appear in the project menu.

### 1.2 Configure Roles & Permissions
1. Go to **Administration** → **Roles and permissions**.
2. Under **Testcase management**, grant permissions as needed:
   - **View** (`view_test_cases`, `view_test_plans`, `view_test_case_executions`)
   - **Add / Edit / Delete** (`add_*`, `edit_*`, `delete_*`)
   - **Manage Catalogues** (`manage_test_suites`, `manage_test_environments`, `manage_test_execution_statuses`)

### 1.3 Plugin Settings
Go to **Administration** → **Plugins** → **Redmine Testcase Management** → **Configure**:
- **Export limits** for Test Cases, Test Plans, and Executions.
- **Issue-page linked executions limit** (default `50`).
- **Issue tab trackers** (comma-separated tracker names where the linked executions block is shown).
- **Copy executions on issue copy** (optional).

### 1.4 Custom Fields (Optional)
Go to **Administration** → **Custom fields** → **New custom field**, and choose **Test cases**, **Test plans**, or **Test case executions**.

---

## 2. Managing Catalogues
- **Test Suites:** Hierarchical folders to organize Test Cases by feature or module.
- **Test Environments:** Target environments (e.g., `Chrome / Linux`, `Staging`, `Production`) selectable during execution.
- **Execution Statuses:** Configurable statuses (default: `Not Run`, `In Progress`, `Passed`, `Failed`, `On Hold`, `Not Applicable`).

---

## 3. Authoring Test Cases
1. Open **Test cases** → **New test case**.
2. Fill in **Name**, **Suite**, **State** (`draft`, `active`, `deprecated`, `archived`), **Priority**, **Preconditions**, and **Scenario / Steps**.
3. Add **Attachments** or **Custom fields** if configured, then click **Create**.
4. Use **Bulk edit** or the right-click **Context menu** on the list to update multiple cases at once.

---

## 4. Test Plans & Execution
1. Open **Test plans** → **New test plan** → set **Name**, **State** (`draft`, `ready`, `running`, `closed`, `archived`), **Estimated bug**, and **Notes**.
2. Assign Test Cases to the plan using **Assign test cases**.
3. Open a Test Plan and click **Execute** next to any Test Case:
   - Select **Status** (`Passed`, `Failed`, `Blocked`, etc.) and **Environment**.
   - Record **Actual result / Comments**, attach screenshots, and link a **Defect Issue** (autocomplete).
4. Linked executions automatically appear on the linked Redmine Issue page.

---

## 5. Import & Export
- **CSV / Spreadsheet Import:** Click **Import** on Test Cases, Test Plans, or Executions. Download the template for exact headers; both canonical keys (`draft`, `passed`) and localized labels are accepted.
- **Exports:** Export filtered lists to **CSV**, **XLS**, **RTF**, or **PDF** using the links at the bottom of any list.
- **Print View:** Use **Print** on Test Cases or Test Plans for a clean printable layout.

---

## 6. Statistics, History & Automation
- **Statistics:** Click **Statistics** on Test Cases or Test Plans to view status breakdowns and progress charts.
- **Change History:** View full audit logs of edits on Test Cases, Plans, and Executions.
- **REST API & JUnit XML:** Integrate CI/CD pipelines by posting JUnit XML results or using `/projects/:project_id/test_cases.json`, `/test_plans.json`, and `/test_case_executions.json` with your Redmine API key.
