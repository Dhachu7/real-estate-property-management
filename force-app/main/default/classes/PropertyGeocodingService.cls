public with sharing class PropertyGeocodingService {

    @AuraEnabled
    public static String geocodeProperty(Id propertyId) {

        if (propertyId == null) {
            throw new AuraHandledException(
                'Property ID is required.'
            );
        }

        if (!Property__c.SObjectType
            .getDescribe().isUpdateable()) {

            throw new AuraHandledException(
                'You do not have permission to update properties.'
            );
        }

        List<Property__c> properties = [
            SELECT Id, Address__c, City__c,
                   State__c, Postal_Code__c, Country__c
            FROM Property__c
            WHERE Id = :propertyId
            WITH USER_MODE
            LIMIT 1
        ];

        if (properties.isEmpty()) {
            throw new AuraHandledException(
                'Property not found.'
            );
        }

        Property__c propertyRecord = properties[0];

        String fullAddress = String.join(
            new List<String>{
                propertyRecord.Address__c,
                propertyRecord.City__c,
                propertyRecord.State__c,
                propertyRecord.Postal_Code__c,
                propertyRecord.Country__c
            },
            ', '
        );

        HttpRequest request = new HttpRequest();

        request.setEndpoint(
            'callout:Geoapify_Geocoding/v1/geocode/search' +
            '?text=' +
            EncodingUtil.urlEncode(fullAddress, 'UTF-8') +
            '&format=json&limit=1'
        );

        request.setMethod('GET');
        request.setTimeout(20000);

        HttpResponse response;

        try {
            response = new Http().send(request);
        } catch (Exception e) {
            throw new AuraHandledException(
                'Unable to connect to the geocoding service.'
            );
        }

        if (response.getStatusCode() != 200) {
            throw new AuraHandledException(
                'Geocoding service returned HTTP ' +
                response.getStatusCode()
            );
        }

        Decimal latitude;
        Decimal longitude;
        String formattedAddress;

        try {

            Map<String, Object> responseData =
                (Map<String, Object>)
                JSON.deserializeUntyped(response.getBody());

            List<Object> results =
                (List<Object>) responseData.get('results');

            if (results == null || results.isEmpty()) {
                throw new AuraHandledException(
                    'No matching address found.'
                );
            }

            Map<String, Object> result =
                (Map<String, Object>) results[0];

            Map<String, Object> rank =
                (Map<String, Object>) result.get('rank');

            String resultType =
                (String) result.get('result_type');

            Set<String> acceptedTypes = new Set<String>{
                'building', 'amenity', 'street'
            };

            if (rank == null ||
                rank.get('confidence') == null ||
                Decimal.valueOf(
                    String.valueOf(rank.get('confidence'))
                ) < 0.6 ||
                !acceptedTypes.contains(resultType)) {

                throw new AuraHandledException(
                    'Address match is not sufficiently precise. ' +
                    'Please verify the property address.'
                );
            }

            if (result.get('lat') == null ||
                result.get('lon') == null) {

                throw new AuraHandledException(
                    'Location coordinates are unavailable.'
                );
            }

            latitude = Decimal.valueOf(
                String.valueOf(result.get('lat'))
            );

            longitude = Decimal.valueOf(
                String.valueOf(result.get('lon'))
            );

            if (latitude < -90 || latitude > 90 ||
                longitude < -180 || longitude > 180) {

                throw new AuraHandledException(
                    'Invalid location coordinates received.'
                );
            }

            formattedAddress =
                (String) result.get('formatted');

        } catch (AuraHandledException e) {

            throw e;

        } catch (Exception e) {

            throw new AuraHandledException(
                'Invalid geocoding response received.'
            );
        }

        Property__c locationUpdate = new Property__c(
            Id = propertyId,
            Location__Latitude__s = latitude.setScale(6),
            Location__Longitude__s = longitude.setScale(6)
        );

        update as user locationUpdate;

        return formattedAddress;
    }
}