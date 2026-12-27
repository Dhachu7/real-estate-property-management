# Real Estate Property Management System

Salesforce DX project for managing properties, tenants, leases, vendors and maintenance requests. Open **Real Estate Management** from the Lightning App Launcher. The Home dashboard shows occupancy, maintenance status and leases expiring in the next 30 days.

## Features

- Property Management lists 25 properties per page with server-side rent, status, furnishing and distance filters. Creation requires one to five JPG or PNG images totaling up to 1 MB. Geoapify supplies location coordinates.
- Creating an occupied property, changing its status to Occupied, or assigning a new tenant while occupied creates a lease task and requests an owner email.
- Lease records support PDF downloads and email attachments through jsPDF. Daily Flows check for expirations one calendar month and one day ahead.
- Maintenance requests route to vendors with the lowest active workload. Vendor and maintenance history tracking records changes.

## Deployment

Use a dedicated Salesforce development org. The source manifest is [manifest/package.xml](manifest/package.xml). Review the target org and scheduled email recipients before activation.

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
## 3. Validate without changing metadata
```bash
sf project deploy start --source-dir force-app/main/default --target-org RealEstateDev --dry-run --wait 30
```
A dry run asks Salesforce to validate against your org without committing metadata. This uses the full source directory to include all dependent metadata. Resolve errors before continuing. The CLI may report a job ID if the operation exceeds the wait; use `sf project deploy report --job-id <JOB_ID> --target-org RealEstateDev`. Replace the placeholder with the actual ID.

## 4. Deploy only after the dry run succeeds
```bash
sf project deploy start --source-dir force-app/main/default --target-org RealEstateDev --wait 30
```
## 5. Grant access and open the app
Assign the manager permission set to the authenticating user if appropriate:
```bash
sf org assign permset --name Real_Estate_Manager --target-org RealEstateDev
sf org open --target-org RealEstateDev
```
In Salesforce, open App Launcher and search for Real Estate Management. The viewer permission set is for an optional separate least-privilege user; don't assign both just to test read-only access. Permission sets add permissions, not remove profile permissions. The System Administrator profile already has elevated access, so it is not a reliable read-only test user.

## Org configuration

- Set the ApiKey authentication parameter on the Geoapify_External named principal in Setup. The project includes the credential reference only.
- Add authorized report users to the Real Estate Reporting public group. Verify page layout assignments and record access for each profile.
- Check the org time zone, workflow user, email deliverability and sender verification before testing notifications. Use controlled test inboxes.
- Allow browser location access for nearby search. Use a valid street address to verify map placement.

## Verification

Use [the functional checklist](docs/VERIFY.md) with fictional records. Run the Apex suite in the development org with the Salesforce CLI.

```bash
sf apex run test --test-level RunLocalTests --code-coverage --result-format human --wait 30 --target-org RealEstateDev
```

The [initial design](docs/DESIGN.md) and [data dictionary](docs/DATA_DICTIONARY.md) document the original model. Current implementation details are in force-app/main/default.

## References
- CLI deploy: https://developer.salesforce.com/docs/platform/salesforce-cli-reference/guide/cli_reference_project_deploy_start.html
- Permission set assignment: https://developer.salesforce.com/docs/platform/salesforce-cli-reference/guide/cli_reference_org_assign_permset.html
- Metadata API permission sets: https://developer.salesforce.com/docs/platform/api-metadata/references/meta-types/v68.0/metadata-permissionset.html
