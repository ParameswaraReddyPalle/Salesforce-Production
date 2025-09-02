@isTest
public class MemberEligibilityCleanupBatchTest {

    @isTest
    static void testMemberEligibilityCleanupBatch() {
        // Prepare Test Data
        List<Member_Eligibility__c> eligibilities = new List<Member_Eligibility__c>();

        for (Integer i = 0; i < 12; i++) {
            eligibilities.add(new Member_Eligibility__c(
                Name = 'Eligibility ' + i,
                Failed__c = (i < 5) // First 5 records will be 'Failed'
            ));
        }
        insert eligibilities;

        // Get initial counts before the batch runs
        Integer initialEligibilityCount = [SELECT count() FROM Member_Eligibility__c];
        Integer initialJobStatusCount = [SELECT count() FROM Job_Status__c];

        // Start Testing
        Test.startTest();

        MemberEligibilityCleanupBatch batchJob = new MemberEligibilityCleanupBatch();
        Id batchId = Database.executeBatch(batchJob);

        Test.stopTest();

        // Assertions

        // Verify all Member_Eligibility__c records are deleted
        Integer finalEligibilityCount = [SELECT count() FROM Member_Eligibility__c];
        System.assertEquals(0, finalEligibilityCount, 'All Member_Eligibility__c records should be deleted.');

        // Verify a Job_Status__c record is created
        Integer finalJobStatusCount = [SELECT count() FROM Job_Status__c];
        System.assertEquals(initialJobStatusCount + 1, finalJobStatusCount, 'One Job_Status__c record should be created.');

        Job_Status__c jobStatus = [SELECT Name, Total_Records__c, Failed_Records__c, Successful_Records__c FROM Job_Status__c WHERE Name = 'Member Eligibility Cleanup Job' LIMIT 1];
        System.assertNotEquals(null, jobStatus, 'Job_Status__c record should not be null.');
        System.assertEquals('Member Eligibility Cleanup Job', jobStatus.Name, 'Job Status name should match.');
        System.assertEquals(12, jobStatus.Total_Records__c, 'Total records should be 12.');
        System.assertEquals(5, jobStatus.Failed_Records__c, 'Failed records should be 5.');
        System.assertEquals(7, jobStatus.Successful_Records__c, 'Successful records should be 7.'); // 12 total - 5 failed
    }
}