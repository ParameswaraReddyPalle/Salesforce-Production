global class MemberEligibilityCleanupJob implements Schedulable {
    
    /**
     * @description : This job will run at the end of the day. After the MergeMemberEligibilityContactBatch and MemberAddressFromAWSBatch jobs are executed.
     * Which will delete successfully processes records from the Member_Eligibility__c object and delete all records from the Member_Address__c object.
     * And also stores the count of records and success and fail counts in the Job_Status__c object.
     * 
     * @param sc SchedulableContext
     * @return void
     */
    global void execute(SchedulableContext sc) {
        processEligiblityCleanupJob();
        processAddressCleanupJob();
        
    }
    
    public void processEligiblityCleanupJob()
    {
        Job_Status__c newJob = new Job_Status__c();
        newJob.Name = 'Member Eligiblity Cleanup Job';
        // Gets the total number of records in the Member_Eligibility__c object.
        newJob.Total_Records__c = [SELECT count() from Member_Eligibility__c];

        // Gets the all  Failed
        newJob.Failed_Records__c = [SELECT count() from Member_Eligibility__c where Failed__c = true];
        
        // Delete the all records
        Database.Delete([SELECT Id 
            FROM Member_Eligibility__c]);
        
        Integer remainingRecords = [SELECT count() from Member_Eligibility__c];

        newJob.Successful_Records__c = newJob.Total_Records__c - newJob.Failed_Records__c;
        //  newJob.Successful_Records__c = newJob.Total_Records__c - (remainingRecords - newJob.Failed_Records__c);
        Database.insert(newJob, false);
        
        // Define the email
        Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();
        
        List<String> toAddressList = new List<String>();
        for (Batch_Report_Mail__mdt mailAddress : [SELECT Id, EmailList__c FROM Batch_Report_Mail__mdt where Label = 'Member Eligibility Process']) {
            toAddressList = mailAddress.EmailList__c.Split(',');
        }
        
        mail.setToAddresses(toAddressList);
        mail.setSubject('Member Eligibility Cleanup Job Status');
        mail.setPlainTextBody(
        		'Please find the below status \n\n'+
                'Member Eligibility Cleanup Process executed successfully. \n' +
                'Total number of records: ' + newJob.Total_Records__c + '\n' +
                'Number of records deleted: ' + newJob.Total_Records__c + '\n'
        );

        // Send the email
        Messaging.sendEmail(new Messaging.SingleEmailMessage[] { mail });
    }
    
    public void processAddressCleanupJob()
    {
        Job_Status__c newJob = new Job_Status__c();
        newJob.Name = 'Member Address Cleanup Job';

        // Total records
        newJob.Total_Records__c = [SELECT count() from Member_AWS_Address__c];

        // Failed and Un-Processed records
        newJob.Failed_Records__c = [SELECT count() from Member_AWS_Address__c where Failed__c = true];
        
        // Delete all records
        Database.Delete([SELECT Id 
            FROM Member_AWS_Address__c]);
        
        // This is always 0
        Integer remainingRecords = [SELECT count() from Member_AWS_Address__c];


        // newJob.Successful_Records__c = newJob.Total_Records__c - (remainingRecords);
        newJob.Successful_Records__c = newJob.Total_Records__c - newJob.Failed_Records__c;
        Database.insert(newJob, false);
        
        // Define the email
        Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();
        
        List<String> toAddressList = new List<String>();
        for (Batch_Report_Mail__mdt mailAddress : [SELECT Id, EmailList__c FROM Batch_Report_Mail__mdt where Label = 'Member Eligibility Process']) {
            toAddressList = mailAddress.EmailList__c.Split(',');
        }
        
        mail.setToAddresses(toAddressList);
        mail.setSubject('Member Address Cleanup Job Status');
        mail.setPlainTextBody(
        		'Please find the below status \n\n'+
                'Member Address Cleanup Process executed successfully. \n' +
                'Total number of records: ' + newJob.Total_Records__c + '\n' +
                'Number of records deleted: ' + newJob.Total_Records__c + '\n'
        );

        // Send the email
        Messaging.sendEmail(new Messaging.SingleEmailMessage[] { mail });
    }

    
}