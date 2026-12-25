@IsTest
private class MaintenanceVendorAssignmentTest {

    private static final String TEST_IMAGE =
        'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+jR1sAAAAASUVORK5CYII=';

    private static Property__c buildProperty() {

        return new Property__c(
            Name = 'Test Apartment',
            Address__c = '12 Sample Street',
            City__c = 'Chennai',
            State__c = 'Tamil Nadu',
            Postal_Code__c = '600053',
            Country__c = 'India',
            Type__c = 'Residential',
            Furnishing_Status__c = 'Furnished',
            Status__c = 'Available',
            Rent__c = 25000,
            Description__c = 'Test property description'
        );
    }

    @TestSetup
    static void setup() {
        PropertyCreationService.createProperty(JSON.serialize(buildProperty()),
            new List<String>{'room.png'}, new List<String>{TEST_IMAGE});
    }

    private static Id propertyId;

    private static Maintenance_Request__c job(Id vendorId, String status) {
        if (propertyId == null) propertyId = [SELECT Id FROM Property__c LIMIT 1].Id;
        return new Maintenance_Request__c(Property__c=propertyId, Vendor__c=vendorId,
            Status__c=status, Description__c='Repair a leaking tap');
    }

    private static List<Vendor__c> vendors() {
        insert new List<Vendor__c>{new Vendor__c(Name='Alpha'), new Vendor__c(Name='Beta')};
        return [SELECT Id FROM Vendor__c ORDER BY Id];
    }

    @IsTest
    static void activeWorkOnly() {
        List<Vendor__c> v = vendors();
        List<Maintenance_Request__c> existing = new List<Maintenance_Request__c>{
            job(null,'Open'), job(null,'In Progress'), job(null,'Open'),
            job(null,'Completed'), job(null,'Cancelled')
        };
        insert existing;
        // Establish a known workload using post-creation reassignment.
        for (Integer i=0; i<existing.size(); i++) {
            existing[i].Vendor__c = i < 2 ? v[0].Id : v[1].Id;
        }
        update existing;
        Maintenance_Request__c next = job(null,'Open');
        insert next;
        System.assertEquals(v[1].Id, [SELECT Vendor__c FROM Maintenance_Request__c WHERE Id=:next.Id].Vendor__c);
        update new Maintenance_Request__c(Id=next.Id, Description__c='Replace the washer');
        System.assertEquals(v[1].Id, [SELECT Vendor__c FROM Maintenance_Request__c WHERE Id=:next.Id].Vendor__c);
    }

    @IsTest
    static void busyPreferenceCannotBypassRouting() {
        List<Vendor__c> v = vendors();
        List<Maintenance_Request__c> batch = new List<Maintenance_Request__c>{
            job(v[1].Id,'Open'), job(v[1].Id,'In Progress')
        };
        insert batch;
        Map<Id,Maintenance_Request__c> saved = new Map<Id,Maintenance_Request__c>(
            [SELECT Vendor__c FROM Maintenance_Request__c]);
        System.assertEquals(v[0].Id, saved.get(batch[1].Id).Vendor__c);
        System.assertEquals(v[1].Id, saved.get(batch[0].Id).Vendor__c);
    }

    @IsTest
    static void bulkBalance() {
        vendors();
        List<Maintenance_Request__c> batch = new List<Maintenance_Request__c>();
        for (Integer i=0; i<200; i++) batch.add(job(null,'Open'));
        Test.startTest();
        insert batch;
        Test.stopTest();
        List<AggregateResult> rows = [SELECT Vendor__c, COUNT(Id) total
            FROM Maintenance_Request__c GROUP BY Vendor__c];
        System.assertEquals(2, rows.size());
        for (AggregateResult row : rows) {
            System.assertNotEquals(null,row.get('Vendor__c'));
            System.assertEquals(100,row.get('total'));
        }
    }

    @IsTest
    static void noVendors() {
        Database.SaveResult result = Database.insert(job(null,'Open'),false);
        System.assertEquals(false,result.isSuccess());
        System.assert(result.getErrors()[0].getMessage().contains('Create a vendor'));
    }
}
