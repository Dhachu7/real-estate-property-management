@IsTest
private class PropertyCreationServiceTest {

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

    @IsTest
    static void testCreateWithMultipleImages() {

        Test.startTest();

        Id propertyId =
            PropertyCreationService.createProperty(
                JSON.serialize(buildProperty()),
                new List<String>{
                    'living-room.png',
                    'bedroom.png'
                },
                new List<String>{
                    TEST_IMAGE,
                    TEST_IMAGE
                }
            );

        Test.stopTest();

        System.assertNotEquals(null, propertyId);

        Property__c savedProperty = [
            SELECT Id, Name, Rent__c
            FROM Property__c
            WHERE Id = :propertyId
        ];

        System.assertEquals(
            'Test Apartment',
            savedProperty.Name
        );

        Integer fileCount = [
            SELECT COUNT()
            FROM ContentDocumentLink
            WHERE LinkedEntityId = :propertyId
        ];

        System.assertEquals(2, fileCount);
    }

    @IsTest
    static void testMissingImages() {

        Boolean exceptionThrown = false;

        try {

            PropertyCreationService.createProperty(
                JSON.serialize(buildProperty()),
                new List<String>(),
                new List<String>()
            );

        } catch (AuraHandledException e) {

            exceptionThrown = true;
        }

        System.assertEquals(true, exceptionThrown);

        System.assertEquals(
            0,
            [SELECT COUNT() FROM Property__c]
        );
    }

    @IsTest
    static void testInvalidFile() {

        Boolean exceptionThrown = false;

        try {

            PropertyCreationService.createProperty(
                JSON.serialize(buildProperty()),
                new List<String>{'document.txt'},
                new List<String>{TEST_IMAGE}
            );

        } catch (AuraHandledException e) {

            exceptionThrown = true;
        }

        System.assertEquals(true, exceptionThrown);
    }

    @IsTest
    static void testDirectPropertyCreationBlocked() {

        Database.SaveResult result =
            Database.insert(buildProperty(), false);

        System.assertEquals(false, result.isSuccess());

        System.assert(
            result.getErrors()[0].getMessage()
                .contains('property image is required')
        );
    }

    @IsTest
    static void testInvalidProperty() {

        Property__c propertyRecord = buildProperty();

        propertyRecord.Address__c = null;

        Boolean exceptionThrown = false;

        try {

            PropertyCreationService.createProperty(
                JSON.serialize(propertyRecord),
                new List<String>{'image.png'},
                new List<String>{TEST_IMAGE}
            );

        } catch (AuraHandledException e) {

            exceptionThrown = true;
        }

        System.assertEquals(true, exceptionThrown);

        System.assertEquals(
            0,
            [SELECT COUNT() FROM Property__c]
        );
    }

    @IsTest
    static void testTooManyImages() {

        List<String> names = new List<String>();
        List<String> images = new List<String>();

        for (Integer i = 0; i < 6; i++) {

            names.add('image' + i + '.png');
            images.add(TEST_IMAGE);
        }

        Boolean exceptionThrown = false;

        try {

            PropertyCreationService.createProperty(
                JSON.serialize(buildProperty()),
                names,
                images
            );

        } catch (AuraHandledException e) {

            exceptionThrown = true;
        }

        System.assertEquals(true, exceptionThrown);
    }

    @IsTest
    static void testMissingPropertyDetails() {

        Boolean exceptionThrown = false;

        try {

            PropertyCreationService.createProperty(
                null,
                new List<String>{'image.png'},
                new List<String>{TEST_IMAGE}
            );

        } catch (AuraHandledException e) {

            exceptionThrown = true;
        }

        System.assertEquals(true, exceptionThrown);
    }
}