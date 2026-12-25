# Real Estate Property Management System — Phase 2 data model

Salesforce DX source-format project for the supplied Salesforce Senior Developer mini project. This is the initial deployable foundation, **not the completed application**.

## What is included
- Five custom objects, 26 custom fields, five lookup relationships, six active validation rules.
- Five standard list views, five page layouts, five custom tabs, one Lightning app and two permission sets.
- Salesforce DX configuration (API 62.0, a deliberately conservative baseline), deployment manifest and local Git ignore rules.
- [Data dictionary](docs/DATA_DICTIONARY.md), [architecture and scope](docs/DESIGN.md), [verification checklist](docs/VERIFY.md).
- Offline XML/reference checker (`python3 scripts/check_metadata.py`).

No credentials, org IDs, tokens, external service keys, or actual customer data are included. No Salesforce connection or live deployment was performed. The metadata needs a successful target-org validation and actual smoke tests before it is considered deployed.

## 1. Prepare your Mac
Install VS Code, Salesforce CLI and the Salesforce Extension Pack. An AI coding extension is optional. Open the extracted project folder (the folder containing `sfdx-project.json`), not the outer Downloads directory.

In VS Code, open Terminal > New Terminal and run:
```bash
sf --version
git --version
pwd
ls
```
If a command is missing, install it before proceeding.
- Salesforce CLI: https://developer.salesforce.com/tools/salesforcecli
- Extension Pack: https://marketplace.visualstudio.com/items?itemName=salesforce.salesforcedx-vscode

## 2. Authenticate the dedicated Developer Edition org
```bash
sf org login web --alias RealEstateDev --set-default
sf org list
```
At the login page, explicitly select the new project org, not your AIforce League org. If the domain requires a custom login URL, use the org's verified My Domain URL with `--instance-url`. Confirm the username and org in the CLI listing before proceeding. Never paste an access token into chat.

## 3. Validate without changing metadata
```bash
sf project deploy start --source-dir force-app/main/default --target-org RealEstateDev --dry-run --wait 30
```
A dry run asks Salesforce to validate against your org without committing metadata. This uses the full source directory to include all dependent metadata. Resolve errors before continuing. The CLI may report a job ID if the operation exceeds the wait; use `sf project deploy report --job-id <JOB_ID> --target-org RealEstateDev`. Replace the placeholder with the actual ID.

## 4. Deploy only after the dry run succeeds
```bash
sf project deploy start --source-dir force-app/main/default --target-org RealEstateDev --wait 30
```
Check the output for success. Do not deploy to production or to a previous challenge org. In case of failure, share the component name and error text (not credentials).

## 5. Grant access and open the app
Assign the manager permission set to the authenticating user if appropriate:
```bash
sf org assign permset --name Real_Estate_Manager --target-org RealEstateDev
sf org open --target-org RealEstateDev
```
In Salesforce, open App Launcher and search for Real Estate Management. The viewer permission set is for an optional separate least-privilege user; don't assign both just to test read-only access. Permission sets add permissions, not remove profile permissions. The System Administrator profile already has elevated access, so it is not a reliable read-only test user.

## 6. Check page layouts and related lists
The named layout metadata is included; profile-specific layout assignment is intentionally not changed.
For each object, go to Setup > Object Manager > object > Page Layouts > Page Layout Assignment. Confirm the named layout is assigned to your intended profile; assign it if needed.
Open the layout in the editor and add related lists as appropriate:
- Property: Files, Lease Agreements, Maintenance Requests; Activity component on Lightning record page for Tasks.
- Tenant: Properties and Lease Agreements.
- Vendor: Maintenance Requests.
- Lease Agreement: Files (for future PDF storage).
Use Lightning App Builder to confirm the record page's Related and Details tabs are available. No override of the standard New button is included at this stage.

## 7. Verify
Follow [the smoke-test checklist](docs/VERIFY.md). The standard list views and New actions are temporary; the custom property UI and image validation come next. Do not label this phase as a finished assessment.

## 8. Track source in local Git (no GitHub required)
From the project root:
```bash
git init
git status
git add .
git commit -m "Initialize real estate data model and Lightning app"
```
If Git asks for identity, configure a local name and email of your choice with `git config user.name` and `git config user.email`. No remote is configured. Commit changes after each verified phase. The final assessment ZIP should contain the intended repository/source and version-control history if required by the evaluator; do not include credentials, CLI auth or dependency caches. This initial ZIP does not contain a Git history.

## Next phases
1. Property LWC: server-side 25-row pagination, filters, create with one or more images, save guard, geocoding and nearby search, map.
2. Tenant assignment and task flow.
3. Lease PDF download and send, expiry automation.
4. Bulk-safe least-workload vendor assignment.
5. Reports and dashboard, end-to-end tests, minimum 80% coverage, recording and final delivery.

## References
- CLI deploy: https://developer.salesforce.com/docs/platform/salesforce-cli-reference/guide/cli_reference_project_deploy_start.html
- Permission set assignment: https://developer.salesforce.com/docs/platform/salesforce-cli-reference/guide/cli_reference_org_assign_permset.html
- Metadata API permission sets: https://developer.salesforce.com/docs/platform/api-metadata/references/meta-types/v68.0/metadata-permissionset.html
