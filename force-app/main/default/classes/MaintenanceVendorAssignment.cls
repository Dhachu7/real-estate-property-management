// Routing must include work across all record owners, regardless of the creator's sharing.
public without sharing class MaintenanceVendorAssignment {
    private static final Set<String> ACTIVE = new Set<String>{'Open', 'In Progress'};

    public static void assignVendors(List<Maintenance_Request__c> requests) {
        if (requests.isEmpty()) return;
        Map<Id, Integer> counts = new Map<Id, Integer>();

        // Serialize competing routing transactions before reading active counts.
        List<Id> vendors = new List<Id>();
        for (Vendor__c vendor : [SELECT Id FROM Vendor__c FOR UPDATE]) {
            vendors.add(vendor.Id);
            counts.put(vendor.Id, 0);
        }
        if (vendors.isEmpty()) {
            for (Maintenance_Request__c item : requests) {
                item.addError('Create a vendor before submitting a maintenance request.');
            }
            return;
        }
        vendors.sort();
        for (AggregateResult row : [
            SELECT Vendor__c, COUNT(Id) workload
            FROM Maintenance_Request__c
            WHERE Vendor__c != null AND Status__c IN :ACTIVE
            GROUP BY Vendor__c
        ]) {
            addWork(counts, (Id) row.get('Vendor__c'), (Integer) row.get('workload'));
        }

        for (Maintenance_Request__c item : requests) {
            // Honor a preference only when it ties for the smallest workload.
            Id chosen = counts.containsKey(item.Vendor__c) ? item.Vendor__c : vendors[0];
            for (Id candidate : vendors) {
                if (counts.get(candidate) < counts.get(chosen)) chosen = candidate;
            }
            item.Vendor__c = chosen;
            if (ACTIVE.contains(item.Status__c)) addWork(counts, chosen, 1);
        }
    }

    private static void addWork(Map<Id, Integer> counts, Id vendorId, Integer amount) {
        Integer current = counts.get(vendorId);
        counts.put(vendorId, (current == null ? 0 : current) + amount);
    }
}
