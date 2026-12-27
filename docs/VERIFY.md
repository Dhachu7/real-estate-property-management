# Functional verification

Use fictional data and controlled inboxes. Record outcomes separately for each target org.

1. Open Home as an authorized user. Compare dashboard figures with the underlying reports.
2. Confirm image-free property creation fails. Create with two images and verify Files, coordinates and map. Exercise price, status, furnishing, distance and pagination with over 25 records.
3. Assign a tenant to two Available properties and check that no tasks appear. Change each status to Occupied and check one task and owner notification per property. Reassign one property. Confirm unrelated edits and clearing the lookup produce no new task or email.
4. Create a lease, verify date and rent validations, download the PDF and check its contents. Send to a controlled inbox and verify the attachment.
5. Verify both reminder schedules and test each expiry window using controlled recipients.
6. Create vendors and maintenance requests. Verify minimum active workload routing, including a manually selected busy vendor. Check history after editing status and vendor contact details.
7. Check manager and viewer access separately, including report folder membership.

## Historical checklist

The following notes describe the initial data-model milestone only.

# Verification checklist

## Status of checks
Offline XML and cross-reference checks only; no Salesforce CLI or target-org test was run by the artifact author. Run the README dry-run and actual deployment yourself. No Apex/LWC code is included, so no Apex test coverage percentage exists yet.

## After successful deployment
1. Setup > Object Manager: confirm 5 custom objects, 26 fields, 5 lookups, 6 active rules and reporting enabled.
2. Setup > App Manager: Real Estate Management appears, with five navigation tabs.
3. Setup > Permission Sets: check Real Estate Manager and Viewer. Confirm the app and tabs are visible for intended users.
4. Confirm the five supplied layouts are assigned where appropriate and required fields appear.
5. Use fictional test records only. Create Tenant "Demo Tenant", Vendor "Demo Vendor"; use a non-delivering test address such as demo@example.invalid.
6. Create Property "Demo Apartment": address, city, state, postal code, country, Residential, Available, rent 25000, description. Optionally fill Furnishing Status and Current Tenant. Verify standard New permits this for the initial phase, even without images (known pending requirement).
7. Create a Lease Agreement with the property/tenant, valid dates, terms, rent. Verify the generated lease number.
8. Create a Maintenance Request with the property, description and optional vendor. Verify the generated request number and Open by default. Vendor assignment is not automated yet.
9. Add another property to the same tenant and check both appear in the tenant related list once configured. Verify multiple historical leases for one property can exist.
10. Confirm List Views > All Properties / All Tenants / All Lease Agreements / All Vendors / All Maintenance Requests.

## Negative cases (expected after deployment)
| Test | Expected |
|---|---|
| Missing address / city / state / postal code / country / property type / rent | Required-field error |
| Rent = -1 | Validation error |
| Empty property description | Validation error |
| End date earlier than start date | Validation error |
| Negative agreed rent or blank terms | Validation error |
| Empty maintenance description | Validation error |
| Lease without property or tenant; request without property | Required-field error |
| Unsupported restricted picklist value via API | Rejected |
| Delete a record with referencing lookups | Blocked by relationship constraint (when user otherwise has delete access) |
| Viewer with only the intended base profile and Viewer set | Can see owned/shared records; cannot create, edit or delete these objects |
| Manager with intended base profile and Manager set | Can create/read/edit owned/shared records; no delete granted by this set |

A record without image, a request without vendor, manually inconsistent occupancy, blank location, and overlapping lease dates are currently possible. These are not covered by this initial metadata deployment; handle image validation, vendor assignment, geocoding and any approved additional business rules in the later phases.
