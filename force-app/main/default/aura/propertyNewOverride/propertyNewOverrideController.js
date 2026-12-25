({

    handleCancel : function(component, event, helper) {

        var navService = component.find("navService");

        navService.navigate({

            type: "standard__objectPage",

            attributes: {

                objectApiName: "Property__c",

                actionName: "list"
            }

        }, true);
    },

    handleSaved : function(component, event, helper) {

        var navService = component.find("navService");

        navService.navigate({

            type: "standard__objectPage",

            attributes: {

                objectApiName: "Property__c",

                actionName: "list"
            }

        }, true);
    }

})