@IsTest
private class LeasePdfEmailServiceTest {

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
        Tenant__c tenant = new Tenant__c(Name='Test Tenant', Email__c='tenant@example.com');
        insert tenant;
        Id propertyId = PropertyCreationService.createProperty(JSON.serialize(buildProperty()),
            new List<String>{'room.png'}, new List<String>{TEST_IMAGE});
        insert new Lease_Agreement__c(Property__c=propertyId, Tenant__c=tenant.Id, Terms__c='Monthly rent',
            Agreed_Monthly_Rent__c=25000, Start_Date__c=Date.today(), End_Date__c=Date.today().addYears(1));
    }

    private static Lease_Agreement__c read() {
        return LeasePdfEmailService.getLease([SELECT Id FROM Lease_Agreement__c LIMIT 1].Id);
    }

    private static String pdf() {
        return EncodingUtil.base64Encode(Blob.valueOf('%PDF-1.3\n%%EOF'));
    }

    @IsTest
    static void queueEmail() {
        Lease_Agreement__c lease = read();
        System.assertEquals('Test Apartment', lease.Property__r.Name);
        Test.startTest();
        LeasePdfEmailService.sendPdf(lease.Id, lease.LastModifiedDate, 'tenant@example.com', pdf());
        System.assertEquals(1, Limits.getEmailInvocations());
        Test.stopTest();
    }

    private static void reject(Lease_Agreement__c lease, String address, String data) {
        try {
            LeasePdfEmailService.sendPdf(lease.Id, lease.LastModifiedDate, address, data);
            System.assert(false, 'Send should have been rejected');
        } catch (AuraHandledException expected) {
            System.assertEquals(0, Limits.getEmailInvocations());
        }
    }

    @IsTest
    static void blockInvalidRequests() {
        Lease_Agreement__c lease = read();
        reject(lease, 'another@example.com', pdf());
        reject(lease, 'tenant@example.com', 'bm90YXBkZg==');
        reject(lease, 'tenant@example.com', null);
        lease = new Lease_Agreement__c(Id=lease.Id);
        reject(lease, 'tenant@example.com', pdf());
    }

    @IsTest
    static void missingEmail() {
        Lease_Agreement__c lease = read();
        update new Tenant__c(Id=lease.Tenant__c, Email__c=null);
        reject(lease, 'tenant@example.com', pdf());
    }
}
