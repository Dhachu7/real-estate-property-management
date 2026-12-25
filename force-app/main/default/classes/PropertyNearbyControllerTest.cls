@IsTest
private class PropertyNearbyControllerTest {

    @TestSetup
    static void setupTestData() {

        createTestProperty(
            'Nearby Property A',
            15000,
            'Available',
            'Furnished',
            13.0827,
            80.2707
        );

        createTestProperty(
            'Nearby Property B',
            25000,
            'Available',
            'Semi-Furnished',
            13.0900,
            80.2800
        );

        createTestProperty(
            'Distant Property',
            45000,
            'Occupied',
            'Unfurnished',
            12.9716,
            77.5946
        );

        createTestProperty(
            'Property Without Location',
            20000,
            'Available',
            'Furnished',
            null,
            null
        );
    }

    private static void createTestProperty(
        String propertyName,
        Decimal rent,
        String status,
        String furnishing,
        Decimal latitude,
        Decimal longitude
    ) {

        Map<String, Object> propertyData =
            new Map<String, Object>{

            'Name' => propertyName,
            'Address__c' => 'Test Address',
            'City__c' => 'Chennai',
            'State__c' => 'Tamil Nadu',
            'Postal_Code__c' => '600040',
            'Country__c' => 'India',
            'Type__c' => 'Residential',
            'Status__c' => status,
            'Furnishing_Status__c' => furnishing,
            'Rent__c' => rent,
            'Description__c' => 'Nearby filter test property'
        };

        String imageData =
            'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+jR1sAAAAASUVORK5CYII=';

        Id propertyId =
            PropertyCreationService.createProperty(
                JSON.serialize(propertyData),
                new List<String>{'property.png'},
                new List<String>{imageData}
            );

        if (latitude != null && longitude != null) {

            update new Property__c(
                Id = propertyId,
                Location__Latitude__s = latitude,
                Location__Longitude__s = longitude
            );
        }
    }

    // Test 1: Nearby properties
    @IsTest
    static void testNearbyProperties() {

        Test.startTest();

        List<Property__c> results =
            PropertyListController.getNearbyProperties(
                null, null, null, null, null,
                13.0827, 80.2707, 10
            );

        Test.stopTest();

        System.assertEquals(2, results.size());

        Set<String> propertyNames = new Set<String>();

        for (Property__c propertyRecord : results) {
            propertyNames.add(propertyRecord.Name);
        }

        System.assert(propertyNames.contains(
            'Nearby Property A'
        ));

        System.assert(propertyNames.contains(
            'Nearby Property B'
        ));
    }

    // Test 2: Nearby filter with price range
    @IsTest
    static void testNearbyWithPriceFilter() {

        Test.startTest();

        List<Property__c> results =
            PropertyListController.getNearbyProperties(
                null, 10000, 20000, null, null,
                13.0827, 80.2707, 10
            );

        Test.stopTest();

        System.assertEquals(1, results.size());

        System.assertEquals(
            'Nearby Property A',
            results[0].Name
        );
    }

    // Test 3: Combined filters
    @IsTest
    static void testCombinedFilters() {

        Test.startTest();

        List<Property__c> results =
            PropertyListController.getNearbyProperties(
                null,
                10000,
                30000,
                'Available',
                'Semi-Furnished',
                13.0827,
                80.2707,
                10
            );

        Test.stopTest();

        System.assertEquals(1, results.size());

        System.assertEquals(
            'Nearby Property B',
            results[0].Name
        );
    }

    // Test 4: No distance filter
    @IsTest
    static void testWithoutDistanceFilter() {

        Test.startTest();

        List<Property__c> results =
            PropertyListController.getNearbyProperties(
                null, null, null, null, null,
                null, null, null
            );

        Test.stopTest();

        System.assertEquals(4, results.size());
    }

    // Test 5: No matching nearby properties
    @IsTest
    static void testNoNearbyProperties() {

        Test.startTest();

        List<Property__c> results =
            PropertyListController.getNearbyProperties(
                null, null, null, null, null,
                28.6139, 77.2090, 1
            );

        Test.stopTest();

        System.assertEquals(0, results.size());
    }

    // Test 6: Distance filter with pagination cursor
    @IsTest
    static void testNearbyPagination() {

        Test.startTest();

        List<Property__c> firstPage =
            PropertyListController.getNearbyProperties(
                null, null, null, null, null,
                13.0827, 80.2707, 10
            );

        System.assertEquals(2, firstPage.size());

        List<Property__c> nextPage =
            PropertyListController.getNearbyProperties(
                firstPage[0].Id,
                null, null, null, null,
                13.0827, 80.2707, 10
            );

        Test.stopTest();

        System.assertEquals(1, nextPage.size());

        System.assertEquals(
            firstPage[1].Id,
            nextPage[0].Id
        );
    }

    // Helper for exception scenarios
    private static void verifyException(
        Decimal latitude,
        Decimal longitude,
        Decimal distanceKm
    ) {

        Boolean exceptionThrown = false;

        Test.startTest();

        try {

            PropertyListController.getNearbyProperties(
                null, null, null, null, null,
                latitude, longitude, distanceKm
            );

        } catch (AuraHandledException e) {

            exceptionThrown = true;
        }

        Test.stopTest();

        System.assertEquals(true, exceptionThrown);
    }

    // Test 7: Missing current location
    @IsTest
    static void testMissingLocation() {

        verifyException(null, null, 10);
    }

    // Test 8: Negative distance
    @IsTest
    static void testNegativeDistance() {

        verifyException(13.0827, 80.2707, -10);
    }

    // Test 9: Zero distance
    @IsTest
    static void testZeroDistance() {

        verifyException(13.0827, 80.2707, 0);
    }

    // Test 10: Invalid latitude
    @IsTest
    static void testInvalidLatitude() {

        verifyException(100, 80.2707, 10);
    }

    // Test 11: Invalid longitude
    @IsTest
    static void testInvalidLongitude() {

        verifyException(13.0827, 200, 10);
    }
}