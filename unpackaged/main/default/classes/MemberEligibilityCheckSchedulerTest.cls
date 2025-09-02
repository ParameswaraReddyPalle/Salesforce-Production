@isTest
public class MemberEligibilityCheckSchedulerTest {

    @isTest
    /**
     * This will cover the todays record count is greater than previous processed record count.
     */
    static void positiveScenario() {
        // Create Job_Status__c record
        Job_Status__c newJob = new Job_Status__c();
        newJob.Name = 'Member Eligiblity Cleanup Job';
        newJob.Total_Records__c = 10;
        newJob.Failed_Records__c = 1;
        newJob.Successful_Records__c = 9;
        insert newJob;

        // Create Member_Eligibility__c record
        List<Member_Eligibility__c> memEligibilityList = new List<Member_Eligibility__c>();
        for(Integer i=0; i<20; i++){
            Member_Eligibility__c memEligibility = new Member_Eligibility__c();
            memEligibility.Name = 'Test Member Eligibility '+i;
            memEligibility.Failed__c = false;

            memEligibilityList.add(memEligibility);
        }
        insert memEligibilityList;

        // Create Job_Status__c record
        Job_Status__c existingJob = new Job_Status__c();
        existingJob.Name = 'Member Address Cleanup Job';
        existingJob.Total_Records__c = 10;
        existingJob.Failed_Records__c = 1;
        existingJob.Successful_Records__c = 9;

        insert existingJob;
        // Create Member_AWS_Address__c

        List<Member_AWS_Address__c> memAWSAddressList = new List<Member_AWS_Address__c>();
        for(Integer i=0; i<20; i++){
            Member_AWS_Address__c memAWSAddress = new Member_AWS_Address__c();
            memAWSAddress.Name = 'Test Member AWS Address '+i;
            memAWSAddress.Failed__c = false;

            memAWSAddressList.add(memAWSAddress);
        }

        insert memAWSAddressList;

        Test.startTest();
            MemberEligibilityCheckScheduler scheduler = new MemberEligibilityCheckScheduler();
            scheduler.execute(null);
        Test.stopTest();

        Job_Status__c jobStatusMemberEligibility = [SELECT Id, Name, Total_Records__c, Difference_Records__c from Job_Status__c WHERE Name = 'Member Eligiblity Check AWS Load Job'][0];

        System.Assert.areEqual(20, jobStatusMemberEligibility.Total_Records__c);
        System.Assert.areEqual(10, jobStatusMemberEligibility.Difference_Records__c);
        
        Job_Status__c jobStatusMemberAddress = [SELECT Id, Name, Total_Records__c, Difference_Records__c from Job_Status__c WHERE Name = 'Member Address Check AWS Load Job'][0];

        System.Assert.areEqual(20, jobStatusMemberAddress.Total_Records__c);
        System.Assert.areEqual(10, jobStatusMemberAddress.Difference_Records__c);

    }

    @IsTest
    /**
     * This will cover the todays record count is lesser than previous processed record count.
     */
    static void negativeScenario() {
        // Create Job_Status__c record
        Job_Status__c newJob = new Job_Status__c();
        newJob.Name = 'Member Eligiblity Cleanup Job';
        newJob.Total_Records__c = 20;
        newJob.Failed_Records__c = 2;
        newJob.Successful_Records__c = 18;
        insert newJob;

        // Create Member_Eligibility__c record
        List<Member_Eligibility__c> memEligibilityList = new List<Member_Eligibility__c>();
        for(Integer i=0; i<10; i++){
            Member_Eligibility__c memEligibility = new Member_Eligibility__c();
            memEligibility.Name = 'Test Member Eligibility '+i;
            memEligibility.Failed__c = false;

            memEligibilityList.add(memEligibility);
        }
        insert memEligibilityList;
        
        // Create Job_Status__c record
        Job_Status__c existingJob = new Job_Status__c();
        existingJob.Name = 'Member Address Cleanup Job';
        existingJob.Total_Records__c = 20;
        existingJob.Failed_Records__c = 2;
        existingJob.Successful_Records__c = 18;
        insert existingJob;

        // Create Member_AWS_Address__c record
        List<Member_AWS_Address__c> memAWSAddressList = new List<Member_AWS_Address__c>();
        for(Integer i=0; i<10; i++){
            Member_AWS_Address__c memAWSAddress = new Member_AWS_Address__c();
            memAWSAddress.Name = 'Test Member AWS Address '+i;
            memAWSAddress.Failed__c = false;

            memAWSAddressList.add(memAWSAddress);
        }

        insert memAWSAddressList;


        Test.startTest();
        MemberEligibilityCheckScheduler scheduler = new MemberEligibilityCheckScheduler();
        scheduler.execute(null);
        Test.stopTest();

        Job_Status__c jobStatusMemberEligibility = [SELECT Id, Name, Total_Records__c, Difference_Records__c FROM Job_Status__c WHERE Name = 'Member Eligiblity Check AWS Load Job'][0];

        System.Assert.areEqual(10, jobStatusMemberEligibility.Total_Records__c);
        System.Assert.areEqual(-10, jobStatusMemberEligibility.Difference_Records__c);

        Job_Status__c jobStatusMemberAddress = [SELECT Id, Name, Total_Records__c, Difference_Records__c FROM Job_Status__c WHERE Name = 'Member Address Check AWS Load Job'][0];

        System.Assert.areEqual(10, jobStatusMemberAddress.Total_Records__c);
        System.Assert.areEqual(-10, jobStatusMemberAddress.Difference_Records__c);
    }
}