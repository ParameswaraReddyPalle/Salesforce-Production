/**
 * Batch Class to create Member Address records FROM MemberAWS Address
 * Send email on batch completion 
 */
public class MemberAddressFromAWSBatch implements Database.Batchable<sObject>, Database.Stateful {
    
    public final static String CLASS_NAME = 'MemberAddressFromAWSBatch';
    private List<Id> updatedContactsIdList = new List<Id>();
   
    /**
     * Method name : start
     * @param batchableContext 
     * @return Database.QueryLocator
     */
    public Database.QueryLocator start(Database.BatchableContext batchableContext){
        return Database.getQueryLocator('SELECT Id, AWS_Key__c, tenantCode__c, ConsumerCode__c, MailingPostalCode, MailingStreet,MailingCity,MailingState , MailingCountry  FROM Contact WHERE AWS_Key__c <> null');
    }

    /**
     * Method Name : execute
     * Description : This method will map the matching contacts with tenant code and consumer code in Member_AWS_Address__c and create a Member_Address__c record against that record
     * @param batchableContext 
     * @param memberAWSAddressList
     */
    public void execute(Database.BatchableContext batchableContext, List<Contact> ContactList){

        // Collect the person Id FROM Member_AWS_Address__c
        Set<String> personIdList = new Set<String>();
        
        try{
            List<Member_Address__c> memberAWSList = [SELECT Id FROM Member_Address__c WHERE Member__c in :ContactList];
            Delete [SELECT Id FROM Member_Address__c WHERE Member__c in :ContactList];
        }catch(Exception ex){
            
        }
        
        // AWS key to Contact Id Map
        Map<String, Id> awsKeys = new Map<String, Id>();
        Map<Id, Contact> contactMap = new Map<Id, Contact>();
        for(Contact contact : ContactList){
            awsKeys.put(contact.AWS_Key__c, contact.Id);
            contactMap.put(contact.Id, contact);
        }
        
        // Insert Member_Address__c with Contact Id
        List<Member_Address__c> memberAddressList = new List<Member_Address__c>();
        
        List<Member_AWS_Address__c> memberAWSAddressList = [SELECT Id, AWS_Key__c, Failed__c, Error_Message__c, Processed__c,
                                                            mailing_addr_line_1__c, mailing_addr_line_2__c, city__c, mailing_state__c,
                                                            country__c, postal_code__c, is_primary__c
                                                            FROM Member_AWS_Address__c WHERE AWS_Key__c in :awsKeys.KeySet()];

        
        Map<Contact,Member_AWS_Address__c> contactToPrimaryMemberAWSMap = new Map<Contact,Member_AWS_Address__c>(); 

        for(Member_AWS_Address__c memberAWSAddressRecord : memberAWSAddressList){
            
            // Collect the Member AWS Address from in map If primary found keep as it is
            Contact contact = contactMap.get(awsKeys.get(memberAWSAddressRecord.AWS_Key__c));
            if (String.isBlank(contact.MailingPostalCode) || String.isBlank(contact.MailingCity)){
                if (contactToPrimaryMemberAWSMap.containsKey(contact)) {

                    Member_AWS_Address__c previousRecordInMap = contactToPrimaryMemberAWSMap.get(contact);
                    if (previousRecordInMap.is_primary__c <> null && previousRecordInMap.is_primary__c.equalsIgnoreCase('false')) {
                        contactToPrimaryMemberAWSMap.put(contact, memberAWSAddressRecord);
                    }
                } else {
                    contactToPrimaryMemberAWSMap.put(contact, memberAWSAddressRecord);
                }
            }

            // Create Member_Address__c

            Member_Address__c memberAddress = new Member_Address__c();

            if (String.isNotBlank(memberAWSAddressRecord.mailing_addr_line_1__c)) {
                memberAddress.Street_1__c = memberAWSAddressRecord.mailing_addr_line_1__c;
            }

            if (String.isNotBlank(memberAWSAddressRecord.mailing_addr_line_2__c)) {
                memberAddress.Street_2__c = memberAWSAddressRecord.mailing_addr_line_2__c;
            }

            if (String.isNotBlank(memberAWSAddressRecord.city__c)) {
                memberAddress.City__c = memberAWSAddressRecord.city__c;
            }

            if (String.isNotBlank(memberAWSAddressRecord.mailing_state__c)) {
                memberAddress.State__c = memberAWSAddressRecord.mailing_state__c;
            }

            if (String.isNotBlank(memberAWSAddressRecord.country__c)) {
                memberAddress.County__c = memberAWSAddressRecord.country__c;
            }

            if (String.isNotBlank(memberAWSAddressRecord.postal_code__c)) {
                memberAddress.Post_Code__c = memberAWSAddressRecord.postal_code__c;
            }

            if (String.isNotBlank(memberAWSAddressRecord.is_primary__c) ) {
                memberAddress.Is_Primary__c = memberAWSAddressRecord.is_primary__c.equalsIgnoreCase('true') ? TRUE : FALSE;
            }
            
            memberAddress.Member__c = contact.Id;

            memberAddressList.add(memberAddress);
        }
        

        List<Contact> contactToUpdateList = new List<Contact>();

        // Update Contacts Mailing Address
        for(Contact contact : contactToPrimaryMemberAWSMap.keySet()){
            Member_AWS_Address__c awsAddress = contactToPrimaryMemberAWSMap.get(contact);
            String mailingStreet = '';
            if (String.isNotBlank(awsAddress.mailing_addr_line_1__c)) {
                mailingStreet = awsAddress.mailing_addr_line_1__c;
            }

            if (String.isNotBlank(awsAddress.mailing_addr_line_2__c)) {
                mailingStreet += ' ' + awsAddress.mailing_addr_line_2__c;
            }

            if (String.isNotBlank(mailingStreet)) {
                contact.MailingStreet = mailingStreet;
            }

            if (String.isNotBlank(awsAddress.city__c)) {
                contact.MailingCity = awsAddress.city__c;
            }

            if (String.isNotBlank(awsAddress.mailing_state__c)) {
                contact.MailingState = awsAddress.mailing_state__c;
            }

            if (String.isNotBlank(awsAddress.postal_code__c)) {
                contact.MailingPostalCode = awsAddress.postal_code__c;
            }
            if (String.isNotBlank(awsAddress.country__c)) {
                contact.MailingCountry = awsAddress.country__c;
            }

            contactToUpdateList.add(contact);

        }

        // Insert Member Address records
        if (!memberAddressList.isEmpty()) {
            
            List<Database.SaveResult> insertResults = Database.insert(memberAddressList, false);
            for(Integer i = 0; i < memberAddressList.size(); i++){
                Database.SaveResult sr = insertResults[i];
                Member_Address__c memberAddress = memberAddressList[i];
				memberAWSAddressList[i].Processed__c = true;
                
                if (!sr.isSuccess()) {
                    String errorMessage = '';
                    for (Database.Error err : sr.getErrors()) {
                        errorMessage += err.getMessage() + '; ';
                    }
                    memberAWSAddressList[i].Error_Message__c = errorMessage;
                    memberAWSAddressList[i].Failed__c = true;
                } else {
                    memberAWSAddressList[i].Member_Address__c = sr.getId();
                    memberAWSAddressList[i].Error_Message__c = '';
                    memberAWSAddressList[i].Failed__c = false;
                }
            }
            System.debug(insertResults.size());
        }

        // Update Contact
        if (!contactToUpdateList.isEmpty()) {
            List<Database.SaveResult> updateResults = Database.update(contactToUpdateList, false);
            for (Integer i = 0; i < updateResults.size(); i++) {
                Database.SaveResult sr = updateResults[i];
                Contact contact = contactToUpdateList[i];
                if (!sr.isSuccess()) {
                    String errorMessage = '';
                    for (Database.Error err : sr.getErrors()) {
                        errorMessage += err.getMessage() + '; ';
                    }
                } else {
                    updatedContactsIdList.add(contact.Id);
                }
            }

        }
                    

		System.debug(memberAddressList.size());
        System.debug(memberAWSAddressList.size());
        // Update the Member_AWS_Address__c records
        Database.update(memberAWSAddressList, false);

    }


    public void finish(Database.BatchableContext bc){
        System.debug(CLASS_NAME + ' finish method:');
        List<String> toAddressList = new List<String>();
        for (Batch_Report_Mail__mdt mailAddress : [SELECT Id, EmailList__c FROM Batch_Report_Mail__mdt WHERE Label = 'Member Eligibility Process']) {
            toAddressList = mailAddress.EmailList__c.Split(',');
        }

        Integer failureCount = 0;
        // If it runs one time its okay
   		String failureRecordsCSV = 'RecordId, Tenant Code,Consumer Code, Error Message\n';
		Integer totalCount = [SELECT count() FROM Member_AWS_Address__c];
        Integer processedCount = [SELECT count() FROM Member_AWS_Address__c WHERE Processed__c = true];
        for(Member_AWS_Address__c address : [SELECT Id, consumer_code__c, tenant_code__c, Error_Message__c FROM Member_AWS_Address__c WHERE Failed__C = true])
        {
            failureCount++;
            failureRecordsCSV += address.Id+','+address.tenant_code__c + ',' + address.consumer_code__c + ',' + address.Error_Message__c + '\n';
        }
        
        Job_Status__c newJob = new Job_Status__c();
        newJob.Name = 'Member Address Process Job';
        newJob.Total_Records__c = totalCount;
        newJob.Total_Processed__c = processedCount;
        newJob.Failed_Records__c = failureCount;
        Database.Insert(newJob, false);
        
        // Create Email to send Attachment to the toAddressList
        Messaging.SingleEmailMessage email = new Messaging.SingleEmailMessage();
        email.setSubject('Member Address Batch Report');
        email.setToAddresses(toAddressList);

        /**
         * If no failure don't attach csv only send the batch executed successfully message
         * write down message as successful and has some failed record in message make plesae find failed records below
        
        email.setPlainTextBody(
            CLASS_NAME + ' Process executed successfully. \n' +
            'Total number of records processed: ' + totalCount + '\n' +
            'Number of records failed: ' + failureCount + '\n' +
            'Number of records successful: ' + (totalCount - failureCount) + '\n' +
            'Please check attached file for more details'
        );*/
        
        String htmlBody = '<p>Please find the below status </p> <br />'+
            '<p>Member Address Batch Process executed. </p><br />' +
            '<p>Total number of records: ' + totalCount + '</p>' +
            '<p> Contacts mailing address updated count: ' + updatedContactsIdList.size() + '</p>'+
            '<p>Number of records successfully processed: ' + (totalCount - failureCount)  + '</p>';
        if(failureCount > 0){
                htmlBody = htmlBody +'<p style="color:red">Number of records failed : ' +  failureCount + '.Please check attached file for more details.</p><br />' ;
        }
        email.setHtmlBody(htmlBody);
        Messaging.EmailFileAttachment csvAttachment = new Messaging.EmailFileAttachment();
        csvAttachment.setFileName(CLASS_NAME+' Records Failure.csv');
        csvAttachment.setBody(Blob.valueOf(failureRecordsCSV));
        Messaging.EmailFileAttachment[] attachments = new List<Messaging.EmailFileAttachment>{csvAttachment};
        System.debug(failureRecordsCSV);

        // Attach csv for updated contact id 
        if (updatedContactsIdList.size() > 0) {
            String updatedContactsIdCSV = 'RecordId\n';
            for(Id contactId : updatedContactsIdList)
            {
                updatedContactsIdCSV += contactId + '\n';
            }

            Messaging.EmailFileAttachment updatedContactsIdCsvAttachment = new Messaging.EmailFileAttachment();
            updatedContactsIdCsvAttachment.setFileName('Mailing Address Updated.csv');
            updatedContactsIdCsvAttachment.setBody(Blob.valueOf(updatedContactsIdCSV));
            attachments.add(updatedContactsIdCsvAttachment);
            
        }
            

        
        email.setFileAttachments(attachments);
        Messaging.SendEmailResult[] results = Messaging.sendEmail(new Messaging.SingleEmailMessage[]{email});
        System.debug(results);
        System.debug(email);
        System.debug(CLASS_NAME + ' end of finish() method');
    }
}