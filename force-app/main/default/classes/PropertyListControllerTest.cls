@IsTest
private class PropertyListControllerTest {

    @TestSetup
    static void setupData() {

        List<Property__c> properties =
            new List<Property__c>();

        for (Integer i = 1; i <= 30; i++) {

            properties.add(new Property__c(
                Name = 'Test Property ' + i,
                Address__c = 'Sample Street ' + i,
                City__c = 'Chennai',
                State__c = 'Tamil Nadu',
                Postal_Code__c = '600053',
                Country__c = 'India',
                Type__c = 'Residential',
                Rent__c = i <= 10 ? 15000 :
                          i <= 20 ? 25000 : 45000,
                Status__c = i <= 20 ?
                    'Available' : 'Occupied',
                Furnishing_Status__c = i <= 10 ?
                    'Furnished' : i <= 20 ?
                    'Semi-Furnished' : 'Unfurnished',
                Description__c = 'Test property description'
            ));
        }

       
String testImage =
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+jR1sAAAAASUVORK5CYII=';

for (Property__c propertyRecord : properties) {

    PropertyCreationService.createProperty(
        JSON.serialize(propertyRecord),
        new List<String>{'test.png'},
        new List<String>{testImage}
    );
}

    }

    @IsTest
    static void testFirstPage() {

        Test.startTest();

        List<Property__c> result =
            PropertyListController.getProperties(null);

        Test.stopTest();

        System.assertEquals(26, result.size());
    }

    @IsTest
    static void testNextPage() {

        Test.startTest();

        List<Property__c> firstPage =
            PropertyListController.getProperties(null);

        List<Property__c> secondPage =
            PropertyListController.getProperties(
                firstPage[24].Id
            );

        Test.stopTest();

        System.assertEquals(5, secondPage.size());

        Set<Id> firstPageIds = new Set<Id>();

        for (Integer i = 0; i < 25; i++) {
            firstPageIds.add(firstPage[i].Id);
        }

        for (Property__c property : secondPage) {
            System.assert(
                !firstPageIds.contains(property.Id)
            );
        }
    }

    @IsTest
    static void testPriceFilter() {

        List<Property__c> result =
            PropertyListController.getFilteredProperties(
                null, 10000, 30000, null, null
            );

        System.assertEquals(20, result.size());
    }

    @IsTest
    static void testAvailabilityFilter() {

        List<Property__c> result =
            PropertyListController.getFilteredProperties(
                null, null, null, 'Available', null
            );

        System.assertEquals(20, result.size());
    }

    @IsTest
    static void testFurnishingFilter() {

        List<Property__c> result =
            PropertyListController.getFilteredProperties(
                null, null, null, null, 'Furnished'
            );

        System.assertEquals(10, result.size());
    }

    @IsTest
    static void testCombinedFilters() {

        List<Property__c> result =
            PropertyListController.getFilteredProperties(
                null,
                20000,
                30000,
                'Available',
                'Semi-Furnished'
            );

        System.assertEquals(10, result.size());
    }

    @IsTest
    static void testNoResults() {

        List<Property__c> result =
            PropertyListController.getFilteredProperties(
                null, 100000, null, null, null
            );

        System.assertEquals(0, result.size());
    }

    @IsTest
    static void testInvalidPriceRange() {

        Boolean exceptionThrown = false;

        try {
            PropertyListController.getFilteredProperties(
                null, 50000, 10000, null, null
            );
        } catch (AuraHandledException e) {
            exceptionThrown = true;
        }

        System.assertEquals(true, exceptionThrown);
    }

    @IsTest
    static void testNegativeRent() {

        Boolean exceptionThrown = false;

        try {
            PropertyListController.getFilteredProperties(
                null, -100, null, null, null
            );
        } catch (AuraHandledException e) {
            exceptionThrown = true;
        }

        System.assertEquals(true, exceptionThrown);
    }

    @IsTest
    static void testLastPage() {

        Property__c lastProperty = [
            SELECT Id
            FROM Property__c
            ORDER BY Id DESC
            LIMIT 1
        ];

        List<Property__c> result =
            PropertyListController.getProperties(
                lastProperty.Id
            );

        System.assertEquals(0, result.size());
    }
}