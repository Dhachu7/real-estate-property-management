trigger MaintenanceRequestTrigger on Maintenance_Request__c (before insert) {
    MaintenanceVendorAssignment.assignVendors(Trigger.new);
}
