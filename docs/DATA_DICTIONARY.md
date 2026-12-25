# Data dictionary
Source: Salesforce Senior Developer – Mini Project supplied by the user.
Required means database-level mandatory unless marked VR (validation rule). Salesforce standard Name is required for text names; auto-number names are generated.

## Tenant — `Tenant__c`

| Label | API name | Type | Required | Origin / notes |
|---|---|---|---|---|
| Tenant Name | Name | Text | Yes | Name requirement; platform-required name |
| Phone Number | Phone__c | Phone | No | Requirement |
| Email | Email__c | Email | No | Requirement |

## Property — `Property__c`

| Label | API name | Type | Required | Origin / notes |
|---|---|---|---|---|
| Property Name | Name | Text | Yes | Name requirement; platform-required name |
| Address | Address__c | Text | Yes | Requirement |
| City | City__c | Text | Yes | Requirement |
| State | State__c | Text | Yes | Requirement |
| Postal Code | Postal_Code__c | Text | Yes | Requirement |
| Country | Country__c | Text | Yes | Requirement |
| Property Type | Type__c | Picklist | Yes | Requirement; Residential, Commercial |
| Furnishing Status | Furnishing_Status__c | Picklist | No | Requirement; Furnished, Semi-Furnished, Unfurnished |
| Availability Status | Status__c | Picklist | Yes | Requirement; Occupied, Available; default Available |
| Rent | Rent__c | Currency | Yes | Requirement; 16 digits, 2 decimal places; zero allowed |
| Description | Description__c | LongTextArea | Yes (VR) | Requirement |
| Current Tenant | Tenant__c | Lookup | No | Design assumption: current tenant lookup; Tenant__c |
| Location | Location__c | Location | No | Design: geocoding and distance search |

## Lease Agreement — `Lease_Agreement__c`

| Label | API name | Type | Required | Origin / notes |
|---|---|---|---|---|
| Lease Agreement Number | Name | Auto Number | Generated | Design assumption: stable generated identifier |
| Property | Property__c | Lookup | Yes | Requirement; Property__c |
| Tenant | Tenant__c | Lookup | Yes | Design assumption: historical tenant and email recipient; Tenant__c |
| Terms | Terms__c | LongTextArea | Yes (VR) | Requirement; requiredness proposed |
| Agreed Monthly Rent | Agreed_Monthly_Rent__c | Currency | Yes | Requirement; 16 digits, 2 decimal places; zero allowed |
| Start Date | Start_Date__c | Date | Yes | Requirement |
| End Date | End_Date__c | Date | Yes | Requirement |

## Vendor — `Vendor__c`

| Label | API name | Type | Required | Origin / notes |
|---|---|---|---|---|
| Vendor Name | Name | Text | Yes | Name requirement; platform-required name |
| Phone Number | Phone__c | Phone | No | Requirement |
| Email | Email__c | Email | No | Requirement |

## Maintenance Request — `Maintenance_Request__c`

| Label | API name | Type | Required | Origin / notes |
|---|---|---|---|---|
| Maintenance Request Number | Name | Auto Number | Generated | Design assumption: stable generated identifier |
| Property | Property__c | Lookup | Yes | Requirement; Property__c |
| Vendor | Vendor__c | Lookup | No | Requirement; optional pending auto-assignment; Vendor__c |
| Status | Status__c | Picklist | Yes | Requirement; Open, In Progress, Completed, Cancelled; default Open |
| Description | Description__c | LongTextArea | Yes (VR) | Requirement; requiredness proposed |

