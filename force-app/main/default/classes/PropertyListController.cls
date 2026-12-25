public with sharing class PropertyListController {

    private static final Integer PAGE_SIZE = 25;

    @AuraEnabled(cacheable=true)
    public static List<Property__c> getProperties(Id lastRecordId) {

        return getFilteredProperties(
            lastRecordId,
            null,
            null,
            null,
            null
        );
    }

    @AuraEnabled
    public static List<Property__c> getFilteredProperties(
        Id lastRecordId,
        Decimal minRent,
        Decimal maxRent,
        String availability,
        String furnishing
    ) {

        return getNearbyProperties(
            lastRecordId,
            minRent,
            maxRent,
            availability,
            furnishing,
            null,
            null,
            null
        );
    }

    @AuraEnabled
    public static List<Property__c> getNearbyProperties(
        Id lastRecordId,
        Decimal minRent,
        Decimal maxRent,
        String availability,
        String furnishing,
        Decimal userLatitude,
        Decimal userLongitude,
        Decimal distanceKm
    ) {

        if (minRent != null && minRent < 0) {
            throw new AuraHandledException(
                'Minimum rent cannot be negative.'
            );
        }

        if (maxRent != null && maxRent < 0) {
            throw new AuraHandledException(
                'Maximum rent cannot be negative.'
            );
        }

        if (minRent != null &&
            maxRent != null &&
            minRent > maxRent) {

            throw new AuraHandledException(
                'Minimum rent cannot exceed maximum rent.'
            );
        }

        if (distanceKm != null) {

            if (distanceKm <= 0) {
                throw new AuraHandledException(
                    'Distance must be greater than zero.'
                );
            }

            if (userLatitude == null ||
                userLongitude == null) {

                throw new AuraHandledException(
                    'Your current location is required.'
                );
            }

            if (userLatitude < -90 ||
                userLatitude > 90 ||
                userLongitude < -180 ||
                userLongitude > 180) {

                throw new AuraHandledException(
                    'Invalid location coordinates.'
                );
            }
        }

        String query =
            'SELECT Id, Name, City__c, State__c, Type__c, ' +
            'Rent__c, Status__c, Furnishing_Status__c ' +
            'FROM Property__c';

        List<String> conditions = new List<String>();

        Map<String, Object> bindValues =
            new Map<String, Object>();

        if (lastRecordId != null) {

            conditions.add('Id > :lastRecordId');

            bindValues.put(
                'lastRecordId',
                lastRecordId
            );
        }

        if (minRent != null) {

            conditions.add('Rent__c >= :minRent');

            bindValues.put('minRent', minRent);
        }

        if (maxRent != null) {

            conditions.add('Rent__c <= :maxRent');

            bindValues.put('maxRent', maxRent);
        }

        if (String.isNotBlank(availability) &&
            availability != 'All') {

            conditions.add('Status__c = :availability');

            bindValues.put(
                'availability',
                availability
            );
        }

        if (String.isNotBlank(furnishing) &&
            furnishing != 'All') {

            conditions.add(
                'Furnishing_Status__c = :furnishing'
            );

            bindValues.put(
                'furnishing',
                furnishing
            );
        }

        if (distanceKm != null) {

            conditions.add(
                'DISTANCE(Location__c, ' +
                'GEOLOCATION(:userLatitude, :userLongitude), ' +
                '\'km\') < :distanceKm'
            );

            bindValues.put(
                'userLatitude',
                userLatitude
            );

            bindValues.put(
                'userLongitude',
                userLongitude
            );

            bindValues.put(
                'distanceKm',
                distanceKm
            );
        }

        if (!conditions.isEmpty()) {

            query += ' WHERE ' +
                String.join(conditions, ' AND ');
        }

        query += ' ORDER BY Id ASC';

        query += ' LIMIT ' +
            String.valueOf(PAGE_SIZE + 1);

        return (List<Property__c>)
            Database.queryWithBinds(
                query,
                bindValues,
                AccessLevel.USER_MODE
            );
    }
}