public with sharing class LeasePdfEmailService {
    @AuraEnabled
    public static Lease_Agreement__c getLease(Id leaseId) {
        List<Lease_Agreement__c> rows = [
            SELECT Id, Name, LastModifiedDate, Tenant__c, Tenant__r.Name, Tenant__r.Email__c,
                   Property__r.Name, Agreed_Monthly_Rent__c, Terms__c, Start_Date__c, End_Date__c
            FROM Lease_Agreement__c WHERE Id = :leaseId WITH USER_MODE
        ];
        if (rows.isEmpty()) throw new AuraHandledException('Lease unavailable. Check record access.');
        return rows[0];
    }

    @AuraEnabled
    public static void sendPdf(Id leaseId, Datetime expectedVersion, String expectedEmail, String pdfBase64) {
        Lease_Agreement__c lease = getLease(leaseId);
        String recipient = lease.Tenant__r.Email__c;
        if (String.isBlank(recipient)) {
            throw new AuraHandledException('Add an email address to the tenant before sending.');
        }
        if (lease.LastModifiedDate != expectedVersion || !recipient.equals(expectedEmail)) {
            throw new AuraHandledException('Lease or recipient changed. Reopen the action to review it.');
        }
        if (String.isBlank(pdfBase64) || pdfBase64.length() > 1400000 ||
            !pdfBase64.startsWith('JVBERi0')) {
            throw new AuraHandledException('A valid PDF up to 1 MB is required.');
        }
        Blob body;
        try {
            body = EncodingUtil.base64Decode(pdfBase64);
        } catch (Exception ex) {
            throw new AuraHandledException('Invalid PDF encoding. Regenerate the attachment.');
        }
        if (body.size() > 1000000) throw new AuraHandledException('PDF exceeds 1 MB.');
        Messaging.EmailFileAttachment attachment = new Messaging.EmailFileAttachment();
        attachment.setFileName(lease.Name + '.pdf');
        attachment.setContentType('application/pdf');
        attachment.setBody(body);
        Messaging.SingleEmailMessage email = new Messaging.SingleEmailMessage();
        email.setToAddresses(new List<String>{recipient});
        email.setSubject('Lease agreement ' + lease.Name);
        email.setPlainTextBody('Hello ' + lease.Tenant__r.Name + ',\n\nAttached is your lease agreement for ' +
            lease.Property__r.Name + '. Please review the attached PDF and reply with any questions.\n\nProperty Management');
        email.setFileAttachments(new List<Messaging.EmailFileAttachment>{attachment});
        email.setSaveAsActivity(false);
        email.setUseSignature(false);
        Messaging.SendEmailResult result = Messaging.sendEmail(new List<Messaging.SingleEmailMessage>{email}, false)[0];
        if (!result.isSuccess()) {
            throw new AuraHandledException('Salesforce could not queue the email. Check the address and email settings.');
        }
    }
}
