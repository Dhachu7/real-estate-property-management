> Historical design notes from the initial data model. See the project README for the implemented scope.

# Architecture and design decisions

## Business requirements and delivery boundaries

| Requirement from the assessment | Phase 2 implementation | Remaining work |
|---|---|---|
| Property fields, required address components, type, availability, images, rent, description | Fields and validations; standard Files (no image field) | Mandatory multi-image creation and standard/API bypass handling |
| Property list filters, 25 records per page (server-side) | Standard list view and searchable field types | Custom LWC/Apex pagination and filtering |
| Geocode address, property map, nearby distance (km) | Location geolocation field | Geocoding integration, map and distance query; browser location permission |
| Tenant name, phone, email; one tenant may rent multiple properties | Tenant object; optional current tenant lookup on Property | Task on assignment and reassignment |
| Lease terms, agreed rent, dates; lease related to only one property | Required property lookup, lease fields, date/rent rules; historical tenant lookup | Lease PDF using jsPDF, download and email buttons |
| Email reminders one month and one day before expiry | End Date and tenant email data model | Idempotent scheduled reminder implementation |
| Vendor contact details and maintenance request fields | Vendor and Maintenance Request objects, property/vendor lookups, status and description | Automatic least-workload vendor allocation |
| Reports: next 30 days' lease expiry, requests by status, occupancy rate | Reporting enabled on objects | Reports and dashboard |
| Bulk efficiency, tests with >=80% coverage, Git ZIP, demo recording | Source files, Git instructions, static checker | Apex/LWC/automation tests, org coverage and final submission |

## Relationships
```mermaid
erDiagram
  TENANT o|--o{ PROPERTY : current_tenant
  TENANT ||--o{ LEASE_AGREEMENT : historical_tenant
  PROPERTY ||--o{ LEASE_AGREEMENT : lease_history
  PROPERTY ||--o{ MAINTENANCE_REQUEST : maintenance
  VENDOR o|--o{ MAINTENANCE_REQUEST : assigned_vendor
```

| Child field | Parent | Reason |
|---|---|---|
| Property__c.Tenant__c | Tenant__c | Many properties may share one tenant; new vacancies can have no tenant. |
| Lease_Agreement__c.Property__c | Property__c | Exactly one property per lease; retain historical leases when a property is rented again. |
| Lease_Agreement__c.Tenant__c | Tenant__c | Snapshot the tenant relationship so a historical PDF and reminder do not use a new occupant. |
| Maintenance_Request__c.Property__c | Property__c | Every request belongs to a property. |
| Maintenance_Request__c.Vendor__c | Vendor__c | Optional initially so later automation can allocate a vendor. |

All five relationships are lookups, not master-detail. This avoids cascade deletion of lease and maintenance history and retains independent record ownership. The restrictive delete constraint protects referenced records. A current tenant lookup must be cleared/reassigned intentionally rather than silently deleting a tenant. A required lookup enforces one parent per child, not one child per parent.

## Additional decisions (assumptions, not explicit requirements)
- Use custom Tenant and Vendor objects rather than Contacts/Accounts, in line with the requested five-object architecture.
- Text names for Property, Tenant and Vendor; auto-number for Lease Agreement (LA-00001...) and Maintenance Request (MR-00001...). Name is required by the platform.
- Postal codes are text (preserves leading zeroes and international formats); currency follows the org currency. Rent values cannot be negative; zero is allowed until the business specifies otherwise.
- Property Type and Status are restricted picklists; status defaults to Available. Maintenance status defaults to Open. Furnishing status is optional. Maintenance uses display capitalization "In Progress" (document says "In progress").
- Lease dates, agreed rent, terms, tenant and property are mandatory; maintenance requires property, status and description. These are proposed requiredness decisions because the assessment does not explicitly mark them all required.
- All date comparisons permit same-day leases; end date before start is invalid.
- Long text descriptions and terms are enforced with validation rules; they are also shown as required on the included layout.
- Latitude and longitude use Location__c, a compound Geolocation field (6 decimal places). It is initially optional so the record can exist before geocoding. Later SOQL uses Location__c and its component fields Location__Latitude__s and Location__Longitude__s.
- Tenant/current-property status synchronization, overlap detection for leases, and reminders' deduplication are not built yet. The document does not prescribe these rules. Do not infer that setting a tenant changes availability automatically in this ZIP.
- All objects use private organization-wide defaults. The manager permission set grants create/read/edit, not delete, Modify All or View All. The viewer grants read. Existing profile/permission-set access remains additive. Sharing/roles and task permissions must be assessed before multi-user production use. Reports only include records the running user can access.
- Standard Task is used later with Property as WhatId (Activities enabled); no custom Task object.
- Property images and generated agreements belong in Salesforce Files (ContentVersion, ContentDocument and ContentDocumentLink); no custom image object, URL list or Attachment.
- Mandatory property image check is **not yet implemented**. Standard creation presently allows a property without an image. A later controlled LWC/Apex transaction must validate at least one authorized image and attach it to the record; evaluate direct UI/API creation and last-file removal too. A simple record validation rule cannot reliably check count of related Files at insert time, and standard file upload normally needs a record ID. Do not use a user-editable "has image" checkbox as proof.
- Vendor workload is proposed to count Open and In Progress requests only, with deterministic tie-breaking and batch-aware increments. This needs confirmation and testing in the automation phase.
- Automated emails, API credentials and actual external calls are intentionally absent; the later workflow needs test email addresses, proper security and org permissions.

## Interview-level explanation
The data model is the database foundation. Objects store information, lookups express associations, validation rules reject invalid saves, and permission sets grant access. LWC/Apex and Flow will consume these stable API names in later phases. Reports use the same record data; no duplicate data store is required.
