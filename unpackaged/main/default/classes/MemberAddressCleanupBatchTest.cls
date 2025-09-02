@isTest
public class MemberAddressCleanupBatchTest {

    @isTest
    static void testMemberAddressCleanupBatch() {
        // Prepare Test Data
        List<Member_AWS_Address__c> addresses = new List<Member_AWS_Address__c>();

        for (Integer i = 0; i < 10; i++) {
            addresses.add(new Member_AWS_Address__c(
                Name = 'Address ' + i,
                Failed__c = (i < 3) // First 3 records will be 'Failed'
            ));
        }
        insert addresses;

        // Get the initial count of records before the batch runs
        Integer initialAddressCount = [SELECT count() FROM Member_AWS_Address__c];
        Integer initialJobStatusCount = [SELECT count() FROM Job_Status__c];

        // Start Testing
        Test.startTest();


        MemberAddressCleanupBatch batchJob = new MemberAddressCleanupBatch();
        Id batchId = Database.executeBatch(batchJob);

        Test.stopTest();

        // Assertions

        // Verify all Member_AWS_Address__c records are deleted
        Integer finalAddressCount = [SELECT count() FROM Member_AWS_Address__c];
        System.assertEquals(0, finalAddressCount, 'All Member_AWS_Address__c records should be deleted.');

        // Verify a Job_Status__c record is created
        Integer finalJobStatusCount = [SELECT count() FROM Job_Status__c];
        System.assertEquals(initialJobStatusCount + 1, finalJobStatusCount, 'One Job_Status__c record should be created.');

        Job_Status__c jobStatus = [SELECT Name, Total_Records__c, Failed_Records__c, Successful_Records__c FROM Job_Status__c WHERE Name = 'Member Address Cleanup Job' LIMIT 1];
        System.assertNotEquals(null, jobStatus, 'Job_Status__c record should not be null.');
        System.assertEquals('Member Address Cleanup Job', jobStatus.Name, 'Job Status name should match.');
        System.assertEquals(10, jobStatus.Total_Records__c, 'Total records should be 10.');
        System.assertEquals(3, jobStatus.Failed_Records__c, 'Failed records should be 3.');
        System.assertEquals(7, jobStatus.Successful_Records__c, 'Successful records should be 7.'); // 10 total - 3 failed
        
    }
}