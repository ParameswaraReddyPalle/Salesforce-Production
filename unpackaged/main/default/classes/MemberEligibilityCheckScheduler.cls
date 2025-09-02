global class MemberEligibilityCheckScheduler implements Schedulable {
    /**
     * @description :This job will run after the data is loaded from AWS into the CRM.
     * To check the eligibility before start of MergeMemberEligibilityContactBatch and MemberAddressFromAWSBatch jobs.
     * Also check the previously processed job from the Job_Status__c object.
     * Compare the total records to be processed today and compare with the previous processed job. If todays records count is  > previous processed job, Send mail highlighted
     * 
     * @param sc SchedulableContext
     * @return void
     */
    global void execute(SchedulableContext sc) {
       	processEligibilityCheckJob();
        processAddressCheckJob();
    }

    public void processEligibilityCheckJob(){
        Job_Status__c newJob = new Job_Status__c();
        newJob.Name = 'Member Eligiblity Check AWS Load Job';

        /**
         * This will get the recently loaded records from AWS. 
         * Failed__c = false condition will avoid failed records from previous processes. Success records will be removed from the list when we run the 
         * MemberEligibilityCleanupJob.processEligibilityCleanupJob() job.
         */ 
        newJob.Total_Records__c = [SELECT count() from Member_Eligibility__c];
        
        List<Job_Status__c> previousCleanupJob = [SELECT Id, Name, Total_Records__c from Job_Status__c WHERE Name = 'Member Eligiblity Cleanup Job' order by createdDate desc limit 1];
        
        newJob.Difference_Records__c = newJob.Total_Records__c - (previousCleanupJob.isEmpty() ? 0 : (previousCleanupJob[0].Total_Records__c));
        Database.insert(newJob, false);
        
        // Define the email
        Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();
        
        List<String> toAddressList = new List<String>();
        for (Batch_Report_Mail__mdt mailAddress : [SELECT Id, EmailList__c FROM Batch_Report_Mail__mdt WHERE Label = 'Member Eligibility Process']) {
            toAddressList = mailAddress.EmailList__c.Split(',');
        }
        
        mail.setToAddresses(toAddressList);
        mail.setSubject('Member Eligibility Check AWS Load Job Status');
        /*mail.setPlainTextBody(
        		'Please find the below status \n\n'+
                'Member Eligibility AWS Load executed. \n' +
                'Total number of records: ' + newJob.Total_Records__c + '\n' +
            	'Yesterday totalrecords: ' + previousCleanupJob[0].Total_Records__c + '\n' +
                'Number of records added/removed '+ newJob.Difference_Records__c+ '\n' 
        );*/
        
        String htmlBody = '<p>ase find the below status </p>'+
                '<p>Member Eligibility AWS Load executed. </p><br />' +
                '<p>Total number of records Today: ' + newJob.Total_Records__c + '</p>' +
            	'<p>Total number of records Yesterday: ' + previousCleanupJob[0].Total_Records__c + '</p>' ;
        if(newJob.Difference_Records__c < 0){
            	htmlBody = htmlBody +'<p style="color:red">Number of records removed from yesterday load '+ newJob.Difference_Records__c+'. This might be AWS appflow or S3 data issue</p><br />' ;
        }else{
            htmlBody = htmlBody +'<p>Number of records Newly added '+ newJob.Difference_Records__c+'</p><br />' ;
        }
                
        
        mail.setHtmlBody(htmlBody);

        // Send the email
        Messaging.sendEmail(new Messaging.SingleEmailMessage[] { mail });
        
        //---Start member eligibility batch
        Database.executeBatch(new MergeMemberEligibilityContactBatch(), 50);
    }
    
    public void processAddressCheckJob(){
        Job_Status__c newJob = new Job_Status__c();
        newJob.Name = 'Member Address Check AWS Load Job';
        newJob.Total_Records__c = [SELECT count() from Member_AWS_Address__c WHERE Failed__c = false];
        
        List<Job_Status__c> previousCleanupJob = [SELECT Id, Name, Total_Records__c from Job_Status__c WHERE Name = 'Member Address Cleanup Job' order by createdDate desc limit 1];
        
        newJob.Difference_Records__c = newJob.Total_Records__c - (previousCleanupJob.isEmpty() ? 0 : (previousCleanupJob[0].Total_Records__c));
        Database.insert(newJob, false);
        
        // Define the email
        Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();
        
        List<String> toAddressList = new List<String>();
        for (Batch_Report_Mail__mdt mailAddress : [SELECT Id, EmailList__c FROM Batch_Report_Mail__mdt WHERE Label = 'Member Eligibility Process']) {
            toAddressList = mailAddress.EmailList__c.Split(',');
        }
        
        mail.setToAddresses(toAddressList);
        mail.setSubject('Member Address Check AWS Load Job Status');
        /*mail.setPlainTextBody(
        		'Please find the below status \n\n'+
                'Member Eligibility AWS Load executed. \n' +
                'Total number of records: ' + newJob.Total_Records__c + '\n' +
            	'Yesterday totalrecords: ' + previousCleanupJob[0].Total_Records__c + '\n' +
                'Number of records added/removed '+ newJob.Difference_Records__c+ '\n' 
        );*/
        
        String htmlBody = '<p>ase find the below status </p>'+
                '<p>Member Address AWS Load executed. </p><br />' +
                '<p>Total number of records Today: ' + newJob.Total_Records__c + '</p>' +
            	'<p>Total number of records Yesterday: ' + previousCleanupJob[0].Total_Records__c + '</p>' ;
        if(newJob.Difference_Records__c < 0){
            	htmlBody = htmlBody +'<p style="color:red">Number of records removed from yesterday load '+ newJob.Difference_Records__c+'. This might be AWS appflow or S3 data issue.</p><br />' ;
        }else{
            htmlBody = htmlBody +'<p>Number of records newly added '+ newJob.Difference_Records__c+'</p><br />' ;
        }
                
        
        mail.setHtmlBody(htmlBody);

        // Send the email
        Messaging.sendEmail(new Messaging.SingleEmailMessage[] { mail });        
    }
}