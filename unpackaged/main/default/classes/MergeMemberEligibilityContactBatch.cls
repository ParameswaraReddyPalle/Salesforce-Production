/**
 * Batch Class to create Member Eligibility Contact.
 * This batch is used to merge Contact with existing member eligibility.
 * @see MergeMemberEligibilityContactBatchTest for batch testing
 */
public class MergeMemberEligibilityContactBatch implements Database.Batchable<sObject>, Database.Stateful {

    public final static String CLASS_NAME = 'MergeMemberEligibilityAndContact-';

    public Integer inserts = 0;
    public Integer updates = 0;

    public Database.QueryLocator start(Database.BatchableContext bc) {
        return Database.getQueryLocator('SELECT Id,year_of_birth__c, Plan_Type__c, AWS_Key__c, first_name__c, last_name__c, Email_Text__c, home_phone_number__c, phone_number__c, dob__c, tenant_code__c, consumer_code__c ,mailing_addr_line_1__c, mailing_addr_line_2__c, city__c, mailing_state__c, country__c, postal_code__c, enrollment_status__c, enrollment_status_source__c  FROM Member_Eligibility__c'); // where id = \'a0XD70000039DaKMAU\'
    }
	
    /*
    * Method name : execute
    * @param bc 
    * @param memberEligibilityList 
    * Description :
	* Checks the member Member_Eligibility__c object with the Contact object 
	* 1) Member_Eligibility__c.Processed__c = true for all the Member_Eligibility__c which enters the batch.
	* 2) Updates the FirstName, LastName , Email , MailingStreet , MailingCity , MailingState , MailingPostalCode , MailingCountry
	* 3) Update the Member_Eligibility__c field: OnError - Error_Message__c 
	*/
    public void execute(Database.BatchableContext bc, List<Member_Eligibility__c> memberEligibilityList){
        
        System.debug(CLASS_NAME + ' start of execute() method');
        
        Set<String> allTenantCodeList = new Set<String>();
        Set<String> allConsumerCodeList = new Set<String>();
		
        // Filtered Member Eligibility : This will store only the member eligibility that has both tenant_code__c and consumer_code__c
        List<Member_Eligibility__c> filteredMemberEligibilityList = new List<Member_Eligibility__c>();
        
        // Code to memberID this will map the `<tenant_code__c>_<consumer_code__c>` to Member eligibility Object used to update the result in the final
        Map<String, Member_Eligibility__c> codeToMemberEligibilityMap = new Map<String, Member_Eligibility__c>();
        
       	// Collect Tenant code and Consumer code
        for (Member_Eligibility__c memberEligibility : memberEligibilityList) {
            if (memberEligibility.tenant_code__c != null && memberEligibility.consumer_code__c != null) {
                allTenantCodeList.add(memberEligibility.tenant_code__c);
                allConsumerCodeList.add(memberEligibility.consumer_code__c);
                filteredMemberEligibilityList.add(memberEligibility);
                codeToMemberEligibilityMap.put(memberEligibility.tenant_code__c + '_' + memberEligibility.consumer_code__c,memberEligibility);
            } else {
                memberEligibility.Error_Message__c = 'Missing Tenant Code or Consumer Code , No record created';
                memberEligibility.Failed__c = true;
                // Added Member Eligibility Processed__c = true
                // memberEligibility.Processed__c = true;
            }
        }
        
        // Collect all the Account with the Tenant Code from the Member Eligibility
        Map<String, Id> tenantAccount = new Map<String, Id>();
        for(Account account: [SELECT Id, sunny_code__c from Account WHERE sunny_code__c in :allTenantCodeList])
        {
            tenantAccount.put(account.sunny_code__c, account.Id);
        }
		System.debug('tenantAccount '+tenantAccount);
		// This will have the `<tenant_code>_<consumer_code>` mapped with the contact in CRM
        Map<String, Contact> codeToContactMap = new Map<String, Contact>();
		
        if (!allTenantCodeList.isEmpty() && !allConsumerCodeList.isEmpty()) {
            List<Contact> contacts = [SELECT Id, AccountId, AWS_Key__c, FirstName, LastName, Email, Phone, HomePhone, tenantCode__c, ConsumerCode__c, 
                                      MailingStreet, MailingCity, MailingState, MailingPostalCode, MailingCountry,
                                      Enroll__c, Enrollment_Status_Source__c , Birthdate, year_of_birth__c , Plan_Type__c
                                     FROM Contact
                                     WHERE tenantCode__c IN :allTenantCodeList AND ConsumerCode__c IN :allConsumerCodeList];

            for (Contact contact : contacts) {
                if (String.isNotBlank(contact.tenantCode__c) && String.isNotBlank(contact.ConsumerCode__c)) {
                    String key = contact.tenantCode__c + '_' + contact.ConsumerCode__c;
                    codeToContactMap.put(key, contact);
                }
            }
        }
		System.debug('codeToContactMap '+codeToContactMap);
        List<Contact> contactsToInsert = new List<Contact>();
        List<Contact> contactsToUpdate = new List<Contact>();


        for (String key : codeToMemberEligibilityMap.KeySet()) {
			System.debug(key);
            Member_Eligibility__c memberEligibility = codeToMemberEligibilityMap.get(key);

            // If no tenant code available for the Member_Eligibility
            if(String.isBlank(memberEligibility.tenant_code__c) || !tenantAccount.containsKey(memberEligibility.tenant_code__c)){
                memberEligibility.Error_Message__c = 'Tenant is not available in SF';
                memberEligibility.Failed__c = true;
                continue;
            }
			
			Boolean hasChange = false;
            String emailRegex = '(?i)[a-z0-9!#$%&\'*+/=?^_`{|}~-]+(?:\\.[a-z0-9!#$%&\'*+/=?^_`{|}~-]+)*@(?:[a-z0-9](?:[a-z0-9-]*[a-z0-9])?\\.)+[a-z0-9](?:[a-z0-9-]*[a-z0-9])?';
			// If existing present change the firstName , LastName , Email , mailing address in the Contact Object
            if (codeToContactMap.containsKey(key)) {
					Contact contact = codeToContactMap.get(key);
                    System.debug('contact '+contact);
                	if(
                        String.isBlank(contact.AWS_Key__c)
                        || (contact.AWS_Key__c != (memberEligibility.tenant_code__c + '_' + memberEligibility.consumer_code__c)))
                    {
                        contact.AWS_Key__c = memberEligibility.tenant_code__c + '_' + memberEligibility.consumer_code__c;
                        hasChange = true;
                    }
                    if(
                        String.isNotBlank(memberEligibility.first_name__c) && 
                        (String.isBlank(contact.FirstName) || !contact.FirstName.equalsIgnoreCase(memberEligibility.first_name__c)
                    )){
                        contact.FirstName = memberEligibility.first_name__c;
                        hasChange = true;
                    }
                    if(
                        String.isNotBlank(memberEligibility.last_name__c) && 
                        (String.isBlank(contact.LastName) || !contact.LastName.equalsIgnoreCase(memberEligibility.last_name__c))
                    ){
                        contact.LastName = memberEligibility.last_name__c;
                        hasChange = true;
                    }
                    // if(
                    //     String.isNotBlank(memberEligibility.email__c) &&
                    //     (String.isBlank(contact.Email) || !contact.Email.equalsIgnoreCase(memberEligibility.email__c))
                    // ){
                    //     contact.Email = memberEligibility.email__c;
                    //     hasChange = true;
                    // }
                    // Email is updated from the Text field instead from email field Modified on Aug 21
                    
                    if (
                            (String.isNotBlank(memberEligibility.Email_Text__c) && Pattern.matches(emailRegex, memberEligibility.Email_Text__c)) &&
                            (String.isBlank(contact.Email) || !contact.Email.equalsIgnoreCase(memberEligibility.Email_Text__c))
                    ) {
                        	contact.Email = memberEligibility.Email_Text__c;
                            hasChange = true;
                    }

                	if(
                        String.isNotBlank(memberEligibility.phone_number__c) &&
                        (String.isBlank(contact.Phone) || !contact.Phone.equalsIgnoreCase(memberEligibility.phone_number__c))
                    ){
                        contact.Phone = memberEligibility.phone_number__c;
                        hasChange = true;
                    }
                	if(
                        String.isNotBlank(memberEligibility.home_phone_number__c) &&
                        // updated the contact.Phone to contact.HomePhone
                        (String.isBlank(contact.HomePhone) || !contact.HomePhone.equalsIgnoreCase(memberEligibility.home_phone_number__c))
                    ){
                        contact.HomePhone = memberEligibility.home_phone_number__c;
                        hasChange = true;
                    }
                	String mailingStreet = '';
                    if(String.isNotBlank(memberEligibility.mailing_addr_line_1__c)){
                        mailingStreet += memberEligibility.mailing_addr_line_1__c;   
                    }
                	if(String.isNotBlank(memberEligibility.mailing_addr_line_2__c)){
                        mailingStreet += ' ' + memberEligibility.mailing_addr_line_2__c;
					}
                	if(
                        String.isNotBlank(mailingStreet) && 
                        (String.isBlank(contact.MailingStreet) || !contact.MailingStreet.equalsIgnoreCase(mailingStreet))    
                    ){
                        contact.MailingStreet = mailingStreet;
                        hasChange = true;
					}
                    if(
                        String.isNotBlank(memberEligibility.city__c) && 
                        (String.isBlank(contact.MailingCity) || !contact.MailingCity.equalsIgnoreCase(memberEligibility.city__c))
                    ){
                        contact.MailingCity = memberEligibility.city__c;
                        hasChange = true;
                    }
                    if(
                        String.isNotBlank(memberEligibility.mailing_state__c) && 
                        (String.isBlank(contact.MailingState) || !contact.MailingState.equalsIgnoreCase(memberEligibility.mailing_state__c))
                    ){
                        contact.MailingState = memberEligibility.mailing_state__c;
                        hasChange = true;
                    }
                    if(
                        String.isNotBlank(memberEligibility.postal_code__c) &&
                        (String.isBlank(contact.MailingPostalCode) || !contact.MailingPostalCode.equalsIgnoreCase(memberEligibility.postal_code__c))
                    ){
                        contact.MailingPostalCode = memberEligibility.postal_code__c;
                        hasChange = true;
                    }
                    if(
                        String.isNotBlank(memberEligibility.country__c) && 
                        (String.isBlank(contact.MailingCountry) || !contact.MailingCountry.equalsIgnoreCase(memberEligibility.country__c))
                    ){
                        contact.MailingCountry = memberEligibility.country__c;
                        hasChange = true;
                    }
                	if(
                        String.isNotBlank(memberEligibility.enrollment_status__c) && 
                        (String.isBlank(contact.Enroll__c) || !contact.Enroll__C.equalsIgnoreCase(memberEligibility.enrollment_status__c))
                    ){
                        contact.Enroll__c = memberEligibility.enrollment_status__c;
                        contact.Enrollment_Status_Source__c  = memberEligibility.enrollment_status_source__c;
                        hasChange = true;
                    }
                    
                    // Update Birth Date
                    if(String.isNotBlank(memberEligibility.dob__c)){
                        try {
                            Date contactDOB = getDateFromString(memberEligibility.dob__c);

                            if(contact.Birthdate != contactDOB){
                                contact.Birthdate = contactDOB;
                                hasChange = true;
                            }

                        } catch (Exception ex) {
                            System.debug(LoggingLevel.ERROR, 'Failed to parse date: ' + memberEligibility.dob__c);
                        }
                    }
                    // Update birth year
                    if(
                        memberEligibility.year_of_birth__c != null &&
                        (contact.year_of_birth__c == null || contact.year_of_birth__c != memberEligibility.year_of_birth__c)
                    ){
                        contact.year_of_birth__c = memberEligibility.year_of_birth__c;
                        hasChange = true;
                    }

                    // Update Plan Type
                    if (
                        	String.isNotBlank(memberEligibility.Plan_Type__c) &&
                            (String.isBlank(contact.Plan_Type__c) || !contact.Plan_Type__c.equalsIgnoreCase(memberEligibility.Plan_Type__c))
                    ) {
                        contact.Plan_Type__c = memberEligibility.Plan_Type__c;
                    }


					System.debug('b=before account check '+contact);
                    // To update the account Id if the contact is associated with different account
                    if(
                        String.isNotBlank(memberEligibility.tenant_code__c) && tenantAccount.containsKey(memberEligibility.tenant_code__c) &&
                        (String.isBlank(contact.AccountId) || contact.AccountId != tenantAccount.get(memberEligibility.tenant_code__c))
                    ){  
                        contact.AccountId = tenantAccount.get(memberEligibility.tenant_code__c);
                        hasChange = true;
                    }
                
                System.debug('after account check  '+hasChange +' contact '+contact);
                if(hasChange){
                    contactsToUpdate.add(contact);
                } else {
                    memberEligibility.Processed__c = true;
                    memberEligibility.Error_Message__c = '';
                    memberEligibility.Failed__c = false;
                    memberEligibility.Member__c = contact.Id;
                }
                    	
            } else {
            	// create only non null values
                    Contact contact = new Contact();
                	contact.AccountId = tenantAccount.get(memberEligibility.tenant_code__c);
                    contact.LastName = String.isBlank(memberEligibility.last_name__c) ? memberEligibility.consumer_code__c : memberEligibility.last_name__c;
                    contact.tenantCode__c = memberEligibility.tenant_code__c;
                    contact.ConsumerCode__c = memberEligibility.consumer_code__c;
                    contact.AWS_Key__c = memberEligibility.tenant_code__c + '_' + memberEligibility.consumer_code__c;
                

                    if (String.isNotBlank(memberEligibility.first_name__c)) {
                        contact.FirstName = memberEligibility.first_name__c;
                    }
                    

                    // Date parsing
                    if(String.isNotBlank(memberEligibility.dob__c))
                    {
                        try {
                            Date birthDate = getDateFromString(memberEligibility.dob__c);
                            contact.Birthdate = birthDate;
                        } catch (Exception ex) {
                            System.debug(LoggingLevel.ERROR, 'Failed to parse date: ' + memberEligibility.dob__c);
                        }

                    }

                    if (String.isNotBlank(memberEligibility.Email_Text__c) && Pattern.matches(emailRegex, memberEligibility.Email_Text__c) ) {
                        contact.Email = memberEligibility.Email_Text__c;
                    }
                    
                    if(
                        String.isNotBlank(memberEligibility.phone_number__c)){
                        contact.Phone = memberEligibility.phone_number__c;
                    }
                	if(
                        String.isNotBlank(memberEligibility.home_phone_number__c)){
                        contact.HomePhone = memberEligibility.home_phone_number__c;
                    }
                    
                    String mailingStreet = '';
                    if (String.isNotBlank(memberEligibility.mailing_addr_line_1__c)) {
                        mailingStreet += memberEligibility.mailing_addr_line_1__c;
                    }
                    if (String.isNotBlank(memberEligibility.mailing_addr_line_2__c)) {
                        mailingStreet += ' ' + memberEligibility.mailing_addr_line_2__c;
                    }
                    if (String.isNotBlank(mailingStreet)) {
                        contact.MailingStreet = mailingStreet;
                    }

                    
                    if(String.isNotBlank(memberEligibility.city__c)){
                        contact.MailingCity = memberEligibility.city__c;
                    }

                    if(String.isNotBlank(memberEligibility.mailing_state__c)){
                        contact.MailingState = memberEligibility.mailing_state__c;
                    }

                    if(String.isNotBlank(memberEligibility.postal_code__c)){
                        contact.MailingPostalCode = memberEligibility.postal_code__c;
                    }

                    if(String.isNotBlank(memberEligibility.country__c)){
                        contact.MailingCountry = memberEligibility.country__c;
                    }
                	if(String.isNotBlank(memberEligibility.enrollment_status__c)){
                        contact.Enroll__c = memberEligibility.enrollment_status__c;
                    	contact.Enrollment_Status_Source__c  = memberEligibility.enrollment_status_source__c;
                    }

                    if (memberEligibility.year_of_birth__c != null) {
                        contact.Year_Of_Birth__c = memberEligibility.year_of_birth__c;
                    }

                    if (String.isNotBlank(memberEligibility.Plan_Type__c)){
                        contact.Plan_Type__c = memberEligibility.Plan_Type__c;
                    }

                    contactsToInsert.add(contact);
            }
        }

        // Perform bulk DML operations and handle results
        if (!contactsToInsert.isEmpty()) {
            Database.SaveResult[] insertResults = Database.insert(contactsToInsert, false);
            for (Integer i = 0; i < insertResults.size(); i++) {
                Database.SaveResult sr = insertResults[i];
                Contact insertedCon = contactsToInsert[i];
                // Retrieve the source Member_Eligibility__c ID using the Contact object
                Member_Eligibility__c memberEligibilityToUpdate = codeToMemberEligibilityMap.get(insertedCon.tenantCode__c + '_' + insertedCon.ConsumerCode__c);

                if (sr.isSuccess()) {
                    inserts++;
					memberEligibilityToUpdate.Processed__c = true;
                    memberEligibilityToUpdate.Error_Message__c = '';
                    memberEligibilityToUpdate.Failed__c = false;
                    memberEligibilityToUpdate.Member__c = insertedCon.Id;
                } else {
                    String errorMessage = '';
                    for (Database.Error err : sr.getErrors()) {
                        errorMessage += err.getMessage() + '; ';
                    }
                    memberEligibilityToUpdate.Error_Message__c = errorMessage;
                    memberEligibilityToUpdate.Failed__c = true;
                }
            }
        }
		System.debug('contactsToUpdate '+contactsToUpdate);
        if (!contactsToUpdate.isEmpty()) {
            Database.SaveResult[] updateResults = Database.update(contactsToUpdate, false);
            for (Integer i = 0; i < updateResults.size(); i++) {
                Database.SaveResult sr = updateResults[i];
                Contact updatedCon = contactsToUpdate[i];
                // Retrieve the source Member_Eligibility__c ID using the Contact object
                Member_Eligibility__c memberEligibilityToUpdate = codeToMemberEligibilityMap.get(updatedCon.tenantCode__c + '_' + updatedCon.ConsumerCode__c);
				System.debug('contactsToUpdate sr.isSuccess() '+sr.isSuccess());
                if (sr.isSuccess()) {
                    updates++;
					memberEligibilityToUpdate.Processed__c = true;
                    memberEligibilityToUpdate.Error_Message__c = '';
                    memberEligibilityToUpdate.Failed__c = false;
                    memberEligibilityToUpdate.Member__c = updatedCon.Id;
                } else {
                    String errorMessage = '';
                    for (Database.Error err : sr.getErrors()) {
                        errorMessage += err.getMessage() + '; ';
                    }
					memberEligibilityToUpdate.Error_Message__c = errorMessage;
                    memberEligibilityToUpdate.Failed__c = true;
                }
            }
        }
        
        // Update the Member_Eligibility__c records
		Database.update(memberEligibilityList, false);
        
        
        System.debug(CLASS_NAME + 'end of execute() method');
        
    }

    public void finish(Database.BatchableContext bc){
        System.debug(CLASS_NAME + 'finish method:');
        List<String> toAddressList = new List<String>();
        for (Batch_Report_Mail__mdt mailAddress : [SELECT Id, EmailList__c FROM Batch_Report_Mail__mdt WHERE Label = 'Member Eligibility Process']) {
            toAddressList = mailAddress.EmailList__c.Split(',');
        }

        // Create Email to send Attachment to the toAddressList
        Messaging.SingleEmailMessage email = new Messaging.SingleEmailMessage();
        email.setSubject('Member Eligibility Salesforce Processing Report');
        email.setToAddresses(toAddressList);
        
         // Failure count for the Member_Eligibility__c object
        Integer failureCount = 0;
        String failureRecordsCSV = 'Consumer Code,Tenant Code, Error Message\n';
        Integer totalCount = [SELECT count() from Member_Eligibility__c];
        Integer processedCount = [SELECT count() from Member_Eligibility__c WHERE Processed__C = true];
        for(Member_Eligibility__c eligibility : [SELECT consumer_code__c, tenant_code__c, Error_Message__c from Member_Eligibility__c WHERE Failed__C = true])
        {
            failureCount++;
            failureRecordsCSV += eligibility.tenant_code__c + ',' + eligibility.consumer_code__c + ',' + eligibility.Error_Message__c + '\n';
        }
        
        Job_Status__c newJob = new Job_Status__c();
        newJob.Name = 'Member Eligiblity Process Job';
        newJob.Total_Records__c = totalCount;
        newJob.Total_Processed__c = processedCount;
        newJob.Failed_Records__c = failureCount;
        newJob.inserts__C = inserts;
        newJob.updates__C = updates;
        Database.Insert(newJob, false);
            
        /**
         * If no failure don't attach csv only send the batch executed successfully message
         * write down message as successful and has some failed record in message make plesae find failed records below
         
            email.setPlainTextBody(
                'Please find the below status \n\n'+
                'Member Eligibility Batch Process executed successfully. \n' +
                'Total number of records: ' + totalCount + '\n' +
                'Number of records sucesfully processed: ' + (totalCount - failureCount)  + '\n' +
                'Number of records failed: ' + failureCount + '\n' +
                'Please check attached file for more details'
            );
			*/
        	String htmlBody = '<p>Please find the below status </p> <br />'+
                '<p>Member Eligibility Batch Process executed. </p><br />' +
                '<p>Total number of records: ' + totalCount + '</p>' +
            	'<p>Successfully processed: ' + (totalCount - failureCount)  + '</p>'+
        		'<p>New Member Added: ' + inserts  + '</p>'+
        		'<p>Existing Members Updated: ' + updates  + '</p>'+
        		'<p>No change in records: ' + (totalCount - (inserts + updates + failureCount))  + '</p>';
        	
            if(failureCount > 0){
                    htmlBody = htmlBody +'<p style="color:red">Number of records failed : ' +  failureCount + '.Please check attached file for more details.</p><br />' ;
            }
        	email.setHtmlBody(htmlBody);
        
            Messaging.EmailFileAttachment csvAttachment = new Messaging.EmailFileAttachment();
            csvAttachment.setFileName(CLASS_NAME+' Records Failure.csv');
            csvAttachment.setBody(Blob.valueOf(failureRecordsCSV));
            email.setFileAttachments(new Messaging.EmailFileAttachment[]{csvAttachment});
        

        Messaging.SendEmailResult[] results = Messaging.sendEmail(new Messaging.SingleEmailMessage[]{email});

        System.debug(CLASS_NAME + ' end of finish() method');
        
        //Start processing the address Job
        Database.executeBatch(new MemberAddressFromAWSBatch(), 50);
    }


    private Date getDateFromString(String dateString){

        // Extract the date part and split it
        // DOB is formatted as YYYY/MM/DDThh:mm:ss.sssZ Where T - separator between date and time.
        List<String> dateParts = dateString.split(' ')[0].split('/');
        
        // Get month, day, year
        Integer month = Integer.valueOf(dateParts[0]);
        Integer day = Integer.valueOf(dateParts[1]);
        Integer year = Integer.valueOf(dateParts[2]);
        // System.debug('*** year: ' + year);
        // System.debug('*** month: ' + month);
        // System.debug('*** day: ' + day);

        // System.debug('*** contact.Birthdate: ' + contact.Birthdate);
        return Date.newInstance(year, month, day);

        
    }

}