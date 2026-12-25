@IsTest
private class PropertyGeocodingServiceTest {

    private class GeocodingMock implements HttpCalloutMock {

        private Integer statusCode;
        private String responseBody;

        public GeocodingMock(Integer statusCode, String responseBody) {
            this.statusCode = statusCode;
            this.responseBody = responseBody;
        }

        public HttpResponse respond(HttpRequest request) {
            HttpResponse response = new HttpResponse();
            response.setStatusCode(statusCode);
            response.setHeader('Content-Type', 'application/json');
            response.setBody(responseBody);
            return response;
        }
    }

    private class CalloutExceptionMock implements HttpCalloutMock {

        public HttpResponse respond(HttpRequest request) {
            throw new CalloutException('Simulated connection timeout');
        }
    }

    @TestSetup
    static void setupTestData() {

        Map<String, Object> propertyData = new Map<String, Object>{
            'Name' => 'Geocoding Test Property',
            'Address__c' => 'Anna Nagar',
            'City__c' => 'Chennai',
            'State__c' => 'Tamil Nadu',
            'Postal_Code__c' => '600040',
            'Country__c' => 'India',
            'Type__c' => 'Residential',
            'Furnishing_Status__c' => 'Furnished',
            'Status__c' => 'Available',
            'Rent__c' => 25000,
            'Description__c' => 'Property for geocoding tests'
        };

        String imageData =
            'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+jR1sAAAAASUVORK5CYII=';

        PropertyCreationService.createProperty(
            JSON.serialize(propertyData),
            new List<String>{'property.png'},
            new List<String>{imageData}
        );
    }

    private static Id getPropertyId() {
        return [
            SELECT Id
            FROM Property__c
            WHERE Name = 'Geocoding Test Property'
            LIMIT 1
        ].Id;
    }

    private static void verifyException(Id propertyId) {

        Boolean exceptionThrown = false;

        Test.startTest();

        try {
            PropertyGeocodingService.geocodeProperty(propertyId);
        } catch (AuraHandledException e) {
            exceptionThrown = true;
        }

        Test.stopTest();

        System.assertEquals(
            true,
            exceptionThrown,
            'An AuraHandledException should be thrown.'
        );
    }

    // Test 1: Successful geocoding
    @IsTest
    static void testSuccessfulGeocoding() {

        Id propertyId = getPropertyId();

        String responseBody =
            '{"results":[{' +
            '"lat":13.0827,' +
            '"lon":80.2707,' +
            '"formatted":"Anna Nagar, Chennai, India",' +
            '"result_type":"building",' +
            '"rank":{"confidence":0.95}' +
            '}]}';

        Test.setMock(
            HttpCalloutMock.class,
            new GeocodingMock(200, responseBody)
        );

        Test.startTest();

        PropertyGeocodingService.geocodeProperty(propertyId);

        Test.stopTest();

        Property__c propertyRecord = [
            SELECT Location__Latitude__s,
                   Location__Longitude__s
            FROM Property__c
            WHERE Id = :propertyId
        ];

        System.assertEquals(
            Decimal.valueOf('13.0827'),
            propertyRecord.Location__Latitude__s
        );

        System.assertEquals(
            Decimal.valueOf('80.2707'),
            propertyRecord.Location__Longitude__s
        );
    }

    // Test 2: No matching address
    @IsTest
    static void testNoMatchingAddress() {

        Test.setMock(
            HttpCalloutMock.class,
            new GeocodingMock(200, '{"results":[]}')
        );

        verifyException(getPropertyId());
    }

    // Test 3: Internal server error
    @IsTest
    static void testApiError() {

        Test.setMock(
            HttpCalloutMock.class,
            new GeocodingMock(500, '{"message":"Server Error"}')
        );

        verifyException(getPropertyId());
    }

    // Test 4: Unauthorized API request
    @IsTest
    static void testUnauthorizedRequest() {

        Test.setMock(
            HttpCalloutMock.class,
            new GeocodingMock(401, '{"message":"Unauthorized"}')
        );

        verifyException(getPropertyId());
    }

    // Test 5: Low confidence
    @IsTest
    static void testLowConfidence() {

        String responseBody =
            '{"results":[{' +
            '"lat":13.0827,' +
            '"lon":80.2707,' +
            '"result_type":"building",' +
            '"rank":{"confidence":0.10}' +
            '}]}';

        Test.setMock(
            HttpCalloutMock.class,
            new GeocodingMock(200, responseBody)
        );

        verifyException(getPropertyId());
    }

    // Test 6: Missing coordinates
    @IsTest
    static void testMissingCoordinates() {

        String responseBody =
            '{"results":[{' +
            '"result_type":"building",' +
            '"rank":{"confidence":0.95}' +
            '}]}';

        Test.setMock(
            HttpCalloutMock.class,
            new GeocodingMock(200, responseBody)
        );

        verifyException(getPropertyId());
    }

    // Test 7: Invalid latitude
    @IsTest
    static void testInvalidLatitude() {

        String responseBody =
            '{"results":[{' +
            '"lat":100,' +
            '"lon":80.2707,' +
            '"result_type":"building",' +
            '"rank":{"confidence":0.95}' +
            '}]}';

        Test.setMock(
            HttpCalloutMock.class,
            new GeocodingMock(200, responseBody)
        );

        verifyException(getPropertyId());
    }

    // Test 8: Invalid longitude
    @IsTest
    static void testInvalidLongitude() {

        String responseBody =
            '{"results":[{' +
            '"lat":13.0827,' +
            '"lon":200,' +
            '"result_type":"building",' +
            '"rank":{"confidence":0.95}' +
            '}]}';

        Test.setMock(
            HttpCalloutMock.class,
            new GeocodingMock(200, responseBody)
        );

        verifyException(getPropertyId());
    }

    // Test 9: Malformed JSON to trigger catch block
    @IsTest
    static void testInvalidResponse() {

        Test.setMock(
            HttpCalloutMock.class,
            new GeocodingMock(200, 'Invalid JSON response')
        );

        verifyException(getPropertyId());
    }

    // Test 10: Null property ID
    @IsTest
    static void testNullPropertyId() {

        verifyException(null);
    }

    // Test 11: Callout exception to trigger catch block
    @IsTest
    static void testCalloutException() {

        Test.setMock(
            HttpCalloutMock.class,
            new CalloutExceptionMock()
        );

        verifyException(getPropertyId());
    }

    // Test 12: Empty response body
    @IsTest
    static void testEmptyResponse() {

        Test.setMock(
            HttpCalloutMock.class,
            new GeocodingMock(200, '')
        );

        verifyException(getPropertyId());
    }

    // Test 13: Missing results key
    @IsTest
    static void testMissingResults() {

        Test.setMock(
            HttpCalloutMock.class,
            new GeocodingMock(200, '{}')
        );

        verifyException(getPropertyId());
    }

    // Test 14: Unsupported result type
    @IsTest
    static void testUnsupportedResultType() {

        String responseBody =
            '{"results":[{' +
            '"lat":13.0827,' +
            '"lon":80.2707,' +
            '"result_type":"country",' +
            '"rank":{"confidence":0.95}' +
            '}]}';

        Test.setMock(
            HttpCalloutMock.class,
            new GeocodingMock(200, responseBody)
        );

        verifyException(getPropertyId());
    }

    // Test 15: Address change clears existing coordinates
    @IsTest
    static void testAddressChangeClearsCoordinates() {

        Id propertyId = getPropertyId();

        Property__c propertyRecord = new Property__c(
            Id = propertyId,
            Location__Latitude__s = 13.0827,
            Location__Longitude__s = 80.2707
        );

        update propertyRecord;

        Test.startTest();

        update new Property__c(
            Id = propertyId,
            Address__c = 'T Nagar'
        );

        Test.stopTest();

        Property__c updatedProperty = [
            SELECT Location__Latitude__s,
                   Location__Longitude__s
            FROM Property__c
            WHERE Id = :propertyId
        ];

        System.assertEquals(
            null,
            updatedProperty.Location__Latitude__s
        );

        System.assertEquals(
            null,
            updatedProperty.Location__Longitude__s
        );
    }
}