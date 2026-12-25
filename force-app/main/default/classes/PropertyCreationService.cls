public with sharing class PropertyCreationService {

    private static Boolean creationAuthorized = false;
    private static final Integer MAX_IMAGES = 5;
    private static final Integer MAX_TOTAL_BYTES = 1000000;

    public static Boolean consumeCreationPermit(
        Integer recordCount
    ) {
        Boolean allowed =
            creationAuthorized && recordCount == 1;

        creationAuthorized = false;

        return allowed;
    }

    @AuraEnabled
    public static Id createProperty(
        String propertyJson,
        List<String> fileNames,
        List<String> fileData
    ) {

        if (fileNames == null || fileData == null ||
            fileNames.isEmpty() ||
            fileNames.size() != fileData.size()) {

            throw new AuraHandledException(
                'Please upload at least one property image.'
            );
        }

        if (fileNames.size() > MAX_IMAGES) {

            throw new AuraHandledException(
                'Maximum five images are allowed.'
            );
        }

        List<ContentVersion> versions =
            new List<ContentVersion>();

        Integer totalBytes = 0;
        Integer encodedLength = 0;

        for (Integer i = 0; i < fileNames.size(); i++) {

            String fileName = fileNames[i];
            String encoded = fileData[i];

            if (String.isBlank(fileName) ||
                String.isBlank(encoded) ||
                fileName.length() > 200 ||
                fileName.contains('/') ||
                fileName.contains('\\')) {

                throw new AuraHandledException(
                    'Invalid image file.'
                );
            }

            String lowerName = fileName.toLowerCase();

            Boolean isPng =
                lowerName.endsWith('.png') &&
                encoded.startsWith('iVBORw0KGgo');

            Boolean isJpeg =
                (lowerName.endsWith('.jpg') ||
                 lowerName.endsWith('.jpeg')) &&
                encoded.startsWith('/9j/');

            if (!isPng && !isJpeg) {

                throw new AuraHandledException(
                    'Only JPG and PNG images are allowed.'
                );
            }

            encodedLength += encoded.length();

            if (encodedLength > 1333340) {

                throw new AuraHandledException(
                    'Total image size cannot exceed 1 MB.'
                );
            }

            Blob imageBody;

            try {

                imageBody =
                    EncodingUtil.base64Decode(encoded);

            } catch (Exception e) {

                throw new AuraHandledException(
                    'Unable to read image: ' + fileName
                );
            }

            totalBytes += imageBody.size();

            if (totalBytes > MAX_TOTAL_BYTES) {

                throw new AuraHandledException(
                    'Total image size cannot exceed 1 MB.'
                );
            }

            versions.add(new ContentVersion(
                Title = fileName,
                PathOnClient = fileName,
                VersionData = imageBody
            ));
        }

        if (String.isBlank(propertyJson)) {

            throw new AuraHandledException(
                'Property details are required.'
            );
        }

        Property__c input;

        try {

            input = (Property__c) JSON.deserialize(
                propertyJson,
                Property__c.class
            );

        } catch (Exception e) {

            throw new AuraHandledException(
                'Invalid property details.'
            );
        }

        if (input == null) {

            throw new AuraHandledException(
                'Property details are required.'
            );
        }

        Property__c propertyRecord = new Property__c(
            Name = input.Name,
            Address__c = input.Address__c,
            City__c = input.City__c,
            State__c = input.State__c,
            Postal_Code__c = input.Postal_Code__c,
            Country__c = input.Country__c,
            Type__c = input.Type__c,
            Furnishing_Status__c =
                input.Furnishing_Status__c,
            Status__c = input.Status__c,
            Rent__c = input.Rent__c,
            Description__c = input.Description__c
        );

        Savepoint sp = Database.setSavepoint();

        try {

            creationAuthorized = true;

            insert as user propertyRecord;

            for (ContentVersion version : versions) {

                version.FirstPublishLocationId =
                    propertyRecord.Id;
            }

            insert as user versions;

        } catch (Exception e) {

            Database.rollback(sp);
            Database.releaseSavepoint(sp);

            throw new AuraHandledException(
                'Unable to save property: ' + e.getMessage()
            );

        } finally {

            creationAuthorized = false;
        }

        Database.releaseSavepoint(sp);

        return propertyRecord.Id;
    }
}