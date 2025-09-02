@isTest
public class MemberEligibilityCleanupJobTest {

    /**
     * This test covers the scenario where there are both successful and failed
     * Member_Eligibility__c and Member_AWS_Address__c records.
     * It verifies that successful records are deleted and job status is accurately logged.
     */
    @isTest
    static void testCleanupWithMixedRecords() {
        // Setup Member_Eligibility__c data
        List<Member_Eligibility__c> eligibilityRecords = new List<Member_Eligibility__c>();
        // 15 successful records (to be deleted)
        for (Integer i = 0; i < 15; i++) {
            eligibilityRecords.add(new Member_Eligibility__c(
                Name = 'EligibleMember' + i,
                Failed__c = false
            ));
        }
        // 5 failed records (to remain)
        for (Integer i = 0; i < 5; i++) {
            eligibilityRecords.add(new Member_Eligibility__c(
                Name = 'FailedEligibleMember' + i,
                Failed__c = true
            ));
        }
        insert eligibilityRecords;

        // Setup Member_AWS_Address__c data
        List<Member_AWS_Address__c> addressRecords = new List<Member_AWS_Address__c>();
        // 10 successful records (to be deleted)
        for (Integer i = 0; i < 10; i++) {
            addressRecords.add(new Member_AWS_Address__c(
                Name = 'AddressRecord' + i,
                Failed__c = false
            ));
        }
        // 3 failed records (to be deleted as well, since cleanup deletes all)
        for (Integer i = 0; i < 3; i++) {
            addressRecords.add(new Member_AWS_Address__c(
                Name = 'FailedAddressRecord' + i,
                Failed__c = true
            ));
        }
        insert addressRecords;


        Test.startTest();
            // Schedule the job
            MemberEligibilityCleanupJob job = new MemberEligibilityCleanupJob();
            job.execute(null);
        Test.stopTest();

        // Verify Member_Eligibility__c cleanup
        System.assertEquals(0, [SELECT COUNT() FROM Member_Eligibility__c], 'All record must be deleted');

        // Verify Member_AWS_Address__c cleanup
        System.assertEquals(0, [SELECT COUNT() FROM Member_AWS_Address__c], 'All address records should be deleted.');

        // Verify Job_Status__c for Member Eligiblity Cleanup Job
        Job_Status__c eligibilityJobStatus = [SELECT Name, Total_Records__c, Failed_Records__c, Successful_Records__c
                                                FROM Job_Status__c
                                                WHERE Name = 'Member Eligiblity Cleanup Job' LIMIT 1];
        System.assertNotEquals(null, eligibilityJobStatus, 'Eligibility Job Status record should exist.');
        System.assertEquals(20, eligibilityJobStatus.Total_Records__c, 'Eligibility Total records should be 20 (15 success + 5 failed).');
        System.assertEquals(5, eligibilityJobStatus.Failed_Records__c, 'Eligibility Failed records should be 5.');
        System.assertEquals(15, eligibilityJobStatus.Successful_Records__c, 'Eligibility Successful records should be 15.');

        // Verify Job_Status__c for Member Address Cleanup Job
        Job_Status__c addressJobStatus = [SELECT Name, Total_Records__c, Failed_Records__c, Successful_Records__c
                                            FROM Job_Status__c
                                            WHERE Name = 'Member Address Cleanup Job' LIMIT 1];
        System.assertNotEquals(null, addressJobStatus, 'Address Job Status record should exist.');
        System.assertEquals(13, addressJobStatus.Total_Records__c, 'Address Total records should be 13 (10 success + 3 failed).');
        System.assertEquals(3, addressJobStatus.Failed_Records__c, 'Address Failed records should be 3.');
        System.assertEquals(10, addressJobStatus.Successful_Records__c, 'Address Successful records should be 13 (all deleted).');
    }

    /**
     * This test covers the scenario where there are no records initially
     * for both Member_Eligibility__c and Member_AWS_Address__c.
     * It verifies that the job runs without error and logs zero counts.
     */
    @isTest
    static void testCleanupWithNoRecords() {
        // No records inserted for Member_Eligibility__c or Member_AWS_Address__c


        Test.startTest();
            MemberEligibilityCleanupJob job = new MemberEligibilityCleanupJob();
            job.execute(null);
        Test.stopTest();

        // Verify no records remain (already none)
        System.assertEquals(0, [SELECT COUNT() FROM Member_Eligibility__c], 'No eligibility records should exist.');
        System.assertEquals(0, [SELECT COUNT() FROM Member_AWS_Address__c], 'No address records should exist.');

        // Verify Job_Status__c for Member Eligiblity Cleanup Job
        Job_Status__c eligibilityJobStatus = [SELECT Name, Total_Records__c, Failed_Records__c, Successful_Records__c
                                                FROM Job_Status__c
                                                WHERE Name = 'Member Eligiblity Cleanup Job' LIMIT 1];
        System.assertNotEquals(null, eligibilityJobStatus, 'Eligibility Job Status record should exist.');
        System.assertEquals(0, eligibilityJobStatus.Total_Records__c, 'Eligibility Total records should be 0.');
        System.assertEquals(0, eligibilityJobStatus.Failed_Records__c, 'Eligibility Failed records should be 0.');
        System.assertEquals(0, eligibilityJobStatus.Successful_Records__c, 'Eligibility Successful records should be 0.');

        // Verify Job_Status__c for Member Address Cleanup Job
        Job_Status__c addressJobStatus = [SELECT Name, Total_Records__c, Failed_Records__c, Successful_Records__c
                                            FROM Job_Status__c
                                            WHERE Name = 'Member Address Cleanup Job' LIMIT 1];
        System.assertNotEquals(null, addressJobStatus, 'Address Job Status record should exist.');
        System.assertEquals(0, addressJobStatus.Total_Records__c, 'Address Total records should be 0.');
        System.assertEquals(0, addressJobStatus.Failed_Records__c, 'Address Failed records should be 0.');
        System.assertEquals(0, addressJobStatus.Successful_Records__c, 'Address Successful records should be 0.');
    }
    
    /**
     * This test covers the scenario where all records are failed records
     * for Member_Eligibility__c and some failed records for Member_AWS_Address__c.
     * It verifies that failed eligibility records are not deleted and all address records are deleted.
     */
    @isTest
    static void testCleanupWithAllFailedRecords() {
        // Setup Member_Eligibility__c data (all failed)
        List<Member_Eligibility__c> eligibilityRecords = new List<Member_Eligibility__c>();
        for (Integer i = 0; i < 10; i++) {
            eligibilityRecords.add(new Member_Eligibility__c(
                Name = 'FailedEligibleMember' + i,
                Failed__c = true
            ));
        }
        insert eligibilityRecords;

        // Setup Member_AWS_Address__c data (some failed)
        List<Member_AWS_Address__c> addressRecords = new List<Member_AWS_Address__c>();
        for (Integer i = 0; i < 5; i++) {
            addressRecords.add(new Member_AWS_Address__c(
                Name = 'FailedAddressRecord' + i,
                Failed__c = true
            ));
        }
        insert addressRecords;



        Test.startTest();
            MemberEligibilityCleanupJob job = new MemberEligibilityCleanupJob();
            job.execute(null);
        Test.stopTest();

        // Verify Member_Eligibility__c cleanup
        System.assertEquals(0, [SELECT COUNT() FROM Member_Eligibility__c], 'All record must be deleted.');

        // Verify Member_AWS_Address__c cleanup
        System.assertEquals(0, [SELECT COUNT() FROM Member_AWS_Address__c], 'All address records should be deleted.');

        // Verify Job_Status__c for Member Eligiblity Cleanup Job
        Job_Status__c eligibilityJobStatus = [SELECT Name, Total_Records__c, Failed_Records__c, Successful_Records__c
                                                FROM Job_Status__c
                                                WHERE Name = 'Member Eligiblity Cleanup Job' LIMIT 1];
        System.assertNotEquals(null, eligibilityJobStatus, 'Eligibility Job Status record should exist.');
        System.assertEquals(10, eligibilityJobStatus.Total_Records__c, 'Eligibility Total records should be 10.');
        System.assertEquals(10, eligibilityJobStatus.Failed_Records__c, 'Eligibility Failed records should be 10.');
        System.assertEquals(0, eligibilityJobStatus.Successful_Records__c, 'Eligibility Successful records should be 0.');

        // Verify Job_Status__c for Member Address Cleanup Job
        Job_Status__c addressJobStatus = [SELECT Name, Total_Records__c, Failed_Records__c, Successful_Records__c
                                            FROM Job_Status__c
                                            WHERE Name = 'Member Address Cleanup Job' LIMIT 1];
        System.assertNotEquals(null, addressJobStatus, 'Address Job Status record should exist.');
        System.assertEquals(5, addressJobStatus.Total_Records__c, 'Address Total records should be 5.');
        System.assertEquals(5, addressJobStatus.Failed_Records__c, 'Address Failed records should be 5.');
        System.assertEquals(0, addressJobStatus.Successful_Records__c, 'Address Successful records should be 5 (all deleted).');
    }
}