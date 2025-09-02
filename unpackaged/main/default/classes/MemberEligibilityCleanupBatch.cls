/**
 * @description This batch Apex class, `MemberEligibilityCleanupBatch`, deletes all `Member_Eligibility__c` records in batches
 * It tracks total and failed records, logs status in `Job_Status__c`, and sends an email notification upon completion
 * Implements `Database.Batchable<SObject>` and `Database.Stateful` for efficient, state-aware processing
 */
global class MemberEligibilityCleanupBatch implements Database.Batchable<SObject>, Database.Stateful, Schedulable {
    
    // Total records
    global Integer totalRecords = 0;
    // Count of 'failed' records
    global Integer failedRecords = 0; 
    
    // Initializes the batch and queries for records for deletion
    global Database.QueryLocator start(Database.BatchableContext bc) {
        return Database.getQueryLocator('SELECT Id, Failed__c FROM Member_Eligibility__c');
    }
    
    // Processes each batch of records by performing the deletion and counting failed records
    global void execute(Database.BatchableContext bc, List<Member_Eligibility__c> memberEligibilityList) {

        for (Member_Eligibility__c record : memberEligibilityList) {
            // Increment the failed count if the record's 'Failed__c' field is true
            if (record.Failed__c) {
                failedRecords++;
            }
        }

        try {
            Database.delete(memberEligibilityList, false); 
        } catch (DmlException e) {
            System.debug('Error deleting records: ' + e.getMessage());
        }
        totalRecords += memberEligibilityList.size(); 
    }
    
    // Finalizes the batch job by recording job status and sending a summary email.
    global void finish(Database.BatchableContext bc) {
        Job_Status__c newJob = new Job_Status__c();
        newJob.Name = 'Member Eligibility Cleanup Job'; // Updated name for this specific job
        newJob.Total_Records__c = totalRecords;
        newJob.Failed_Records__c = failedRecords;
        newJob.Successful_Records__c = totalRecords - failedRecords;
        
        Database.insert(newJob, false); // Creates the Job Status record.
        
        sendEmail('Member Eligibility Cleanup Job Status', totalRecords, 'Member Eligibility Process'); // Sends the email notification
    }
    
    // Helper method to send email notifications based on custom metadata settings
    private void sendEmail(String subject, Integer total, String metadataLabel) {
        List<String> toAddressList = new List<String>();
        for (Batch_Report_Mail__mdt mailAddress : [SELECT EmailList__c FROM Batch_Report_Mail__mdt WHERE Label = :metadataLabel]) {
            toAddressList = mailAddress.EmailList__c.Split(',');
        }
        
        if (!toAddressList.isEmpty()) {
            Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();
            mail.setToAddresses(toAddressList);
            mail.setSubject(subject);
            mail.setPlainTextBody(
                'Please find the below status \n\n' +
                'Process executed successfully.\n' +
                'Total number of records: ' + total + '\n' +
                'Number of records deleted: ' + total + '\n'
            );
            Messaging.sendEmail(new Messaging.SingleEmailMessage[] { mail });
        }
    }

	global void execute(SchedulableContext sc) {
        MemberEligibilityCleanupBatch memberEligibilityCleanupBatch = new MemberEligibilityCleanupBatch();
        Database.executeBatch(memberEligibilityCleanupBatch);
    }
}