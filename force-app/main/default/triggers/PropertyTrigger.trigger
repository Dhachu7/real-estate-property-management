trigger PropertyTrigger on Property__c (
    before insert,
    before update
) {

    if (Trigger.isInsert) {

        if (!PropertyCreationService.consumeCreationPermit(
            Trigger.new.size()
        )) {

            for (Property__c propertyRecord : Trigger.new) {

                propertyRecord.addError(
                    'At least one property image is required. ' +
                    'Create properties using the New Property ' +
                    'button in Property Management.'
                );
            }
        }
    }

    if (Trigger.isUpdate) {

        for (Property__c propertyRecord : Trigger.new) {

            Property__c oldProperty =
                Trigger.oldMap.get(propertyRecord.Id);

            Boolean addressChanged =

                propertyRecord.Address__c !=
                    oldProperty.Address__c ||

                propertyRecord.City__c !=
                    oldProperty.City__c ||

                propertyRecord.State__c !=
                    oldProperty.State__c ||

                propertyRecord.Postal_Code__c !=
                    oldProperty.Postal_Code__c ||

                propertyRecord.Country__c !=
                    oldProperty.Country__c;

            if (addressChanged) {

                propertyRecord.Location__Latitude__s = null;
                propertyRecord.Location__Longitude__s = null;
            }
        }
    }
}