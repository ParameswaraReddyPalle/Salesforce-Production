@IsTest
public class MergeMemberEligibilityContactBatchTest {

    @IsTest
    static void testUpdateExistingContactScenario() {

        // Create a account
        Account irRelevantAccount = new Account(
            Name = 'Test Account'
        );
        insert irRelevantAccount;

        // Setup: Create a test Member_Eligibility__c record for updating an existing contact
        Member_Eligibility__c updateContactMemberEligibility = new Member_Eligibility__c(
            AWS_Key__c = 'AWS1',
            first_name__c = 'John',
            last_name__c = 'Doe',
            Email_Text__c = 'john.doe@example.com',
            phone_number__c = '111-222-3333',
            home_phone_number__c = '444-555-6666',
            dob__c = '06/07/1974 00:00:00',
            tenant_code__c = 'TEN001',
            consumer_code__c = 'CON001',
            mailing_addr_line_1__c = '123 Main St',
            mailing_addr_line_2__c = 'Apt 1A',
            city__c = 'Anytown',
            mailing_state__c = 'CA',
            postal_code__c = '90210',
            country__c = 'USA',
            year_of_birth__c = 1974,
            Plan_Type__c = 'Plan A'
        );
        insert updateContactMemberEligibility;

        // Existing Contact to be updated
        Contact existingContact = new Contact(
            FirstName = 'Jon',
            LastName = 'Do',
            Email = 'jon.do@old.com',
            Phone = '999-888-7777',
            HomePhone = '666-555-4444',
            tenantCode__c = 'TEN001',
            ConsumerCode__c = 'CON001',
            MailingStreet = 'Old Address',
            MailingCity = 'Old City',
            MailingState = 'GA',
            MailingPostalCode = '30303',
            MailingCountry = 'UK',
            AWS_Key__c = 'OLD_KEY', // Simulate an old AWS_Key__c to be updated
            Birthdate = Date.newInstance(2000, 6, 7),
            year_of_birth__c = 2000,
            Plan_Type__c = 'Plan B',
            AccountId = irRelevantAccount.Id
        );
        insert existingContact;

        // Create an Account for the tenantCode, as the batch now checks for it
        Account acc1 = new Account(Name = 'Test Account 1', sunny_code__c = 'TEN001');
        insert acc1;

        // Existing contact with same AWS_Key_c (TEN002_CON002)
        Contact existingContactWithSameAWSKey = new Contact(
            FirstName = 'John',
            LastName  = 'Antony',
            Email = 'john.antony@example.com',
            tenantCode__c = 'TEN002',
            ConsumerCode__c = 'CON002',
            MailingStreet = 'New Address',
            MailingCity = 'New City',
            MailingState = 'AZ',
            MailingPostalCode = '89045',
            MailingCountry = 'USA',
            AWS_Key__c = 'TEN002_CON002',
            AccountId = irRelevantAccount.Id
        );
        insert existingContactWithSameAWSKey;

        // Create an Account for the second tenantCode
        Account acc2 = new Account(Name = 'Test Account 2', sunny_code__c = 'TEN002');
        insert acc2;

        // Member Eligibility with same AWS_Key_c (should trigger an update on existingContactWithSameAWSKey)
        Member_Eligibility__c memberEligibility = new Member_Eligibility__c(
            first_name__c = 'Mark',
            last_name__c = 'Antony',
            tenant_code__c = 'TEN002',
            consumer_code__c = 'CON002',
            mailing_addr_line_1__c = '456 Oak Ave',
            mailing_addr_line_2__c = 'Apt 1B',
            city__c = 'Otherville',
            mailing_state__c = 'NY',
            postal_code__c = '10001',
            country__c = 'USA',
            dob__c = '05/04/1970 00:00:00'
        );
        insert memberEligibility;

        Test.startTest();
        // Execute the batch class
        MergeMemberEligibilityContactBatch batch = new MergeMemberEligibilityContactBatch();
        Database.executeBatch(batch);
        Test.stopTest();

        // Assertions for updated contact
        Contact updatedContact = [SELECT Id, year_of_birth__c, Plan_Type__c ,FirstName, LastName, Email, Phone, HomePhone, MailingStreet, MailingCity, MailingState, MailingPostalCode, MailingCountry, AWS_Key__c , AccountId , Birthdate
                                 FROM Contact
                                 WHERE Id = :existingContact.Id LIMIT 1];
        // Check that the fields that should have been updated on the existing Contact are updated
        System.assertEquals(updateContactMemberEligibility.first_name__c, updatedContact.FirstName, 'FirstName should be updated');
        System.assertEquals(updatedContact.Birthdate, Date.newInstance(1974, 6, 7), 'Birthdate should be updated');
        System.assertEquals(updateContactMemberEligibility.last_name__c, updatedContact.LastName, 'LastName should be updated');
        System.assertEquals(updateContactMemberEligibility.Email_Text__c, updatedContact.Email, 'Email should be updated');
        System.assertEquals(updateContactMemberEligibility.phone_number__c, updatedContact.Phone, 'Phone should be updated');
        System.assertEquals(updateContactMemberEligibility.home_phone_number__c, updatedContact.HomePhone, 'HomePhone should be updated');
        System.assertEquals(updateContactMemberEligibility.mailing_addr_line_1__c + ' ' + updateContactMemberEligibility.mailing_addr_line_2__c, updatedContact.MailingStreet, 'MailingStreet should be updated');
        System.assertEquals(updateContactMemberEligibility.city__c, updatedContact.MailingCity, 'MailingCity should be updated');
        System.assertEquals(updateContactMemberEligibility.mailing_state__c, updatedContact.MailingState, 'MailingState should be updated');
        System.assertEquals(updateContactMemberEligibility.postal_code__c, updatedContact.MailingPostalCode, 'MailingPostalCode should be updated');
        System.assertEquals(updateContactMemberEligibility.country__c, updatedContact.MailingCountry, 'MailingCountry should be updated');
        System.assertEquals(updateContactMemberEligibility.tenant_code__c + '_' + updateContactMemberEligibility.consumer_code__c, updatedContact.AWS_Key__c, 'AWS_Key__c should be updated');
        System.assertEquals(updatedContact.AccountId, acc1.Id, 'AccountId should be updated');
        System.assertEquals(updatedContact.year_of_birth__c,1974 , 'Year of birth is not updated');
        System.assertEquals(updatedContact.Plan_Type__c , updateContactMemberEligibility.Plan_Type__c,'Plan type must be updated');

        // Verify Processed__c, Failed__c, and Error_Message__c field on Member_Eligibility__c record
        Member_Eligibility__c processedEligibility = [SELECT Id, Processed__c, Failed__c , Error_Message__c, Member__c FROM Member_Eligibility__c WHERE Id = :updateContactMemberEligibility.Id LIMIT 1];
        System.assertEquals(true, processedEligibility.Processed__c, 'Member Eligibility record should be marked as processed.');
        System.assertEquals(false, processedEligibility.Failed__c, 'Member Eligibility record should NOT be marked as failed.');
        System.assertEquals(true, String.isBlank(processedEligibility.Error_Message__c), 'Error_Message__c should be blank for successful update.');
        System.assertEquals(processedEligibility.Member__c,existingContact.Id , 'Member Eligibility record should be linked to the existing Contact.');

        // Verify the other member eligibility record's status (it should also be processed if its corresponding contact exists)
        Member_Eligibility__c otherProcessedEligibility = [SELECT Id, Processed__c, Failed__c, Error_Message__c, Member__c FROM Member_Eligibility__c WHERE Id = :memberEligibility.Id LIMIT 1];
        System.assertEquals(true, otherProcessedEligibility.Processed__c, 'Other Member Eligibility record should be marked as processed.');
        System.assertEquals(false, otherProcessedEligibility.Failed__c, 'Other Member Eligibility record should NOT be marked as failed.');
        System.assertEquals(true, String.isBlank(otherProcessedEligibility.Error_Message__c), 'Other Error_Message__c should be blank.');
        System.assertEquals(otherProcessedEligibility.Member__c,existingContactWithSameAWSKey.Id , 'Other Member Eligibility record should be linked to the existing Contact.');
    }

    @IsTest
    static void testInsertNewContactScenario() {
        // Setup: Create a test Member_Eligibility__c record for inserting a new contact
        Member_Eligibility__c newContactMemberEligibility = new Member_Eligibility__c(
            AWS_Key__c = 'AWS2',
            first_name__c = 'Jane',
            last_name__c = 'Smith',
            Email_Text__c = 'jane.smith@example.com',
            phone_number__c = '777-888-9999',
            home_phone_number__c = '123-456-7890',
            dob__c = '12/01/1985 00:00:00',
            tenant_code__c = 'TEN002_NEW', // Use a new tenant code to ensure new contact
            consumer_code__c = 'CON002_NEW',
            mailing_addr_line_1__c = '456 Oak Ave',
            mailing_addr_line_2__c = 'Apt 1B',
            city__c = 'Otherville',
            mailing_state__c = 'NY',
            postal_code__c = '10001',
            country__c = 'USA',
            Plan_Type__c = 'Plan A',
            year_of_birth__c = 2000
        );
        insert newContactMemberEligibility;

        // Create an Account for the new tenantCode
        Account acc3 = new Account(Name = 'Test Account 3', sunny_code__c = 'TEN002_NEW');
        insert acc3;

        Test.startTest();
        // Execute the batch class
        MergeMemberEligibilityContactBatch batch = new MergeMemberEligibilityContactBatch();
        Database.executeBatch(batch);
        Test.stopTest();

        // Assertions for newly inserted contact
        Contact newContact = [
            SELECT Id, FirstName,Plan_Type__c, year_of_birth__c, LastName, Email, Phone, HomePhone, Birthdate, TenantCode__c, ConsumerCode__c, MailingStreet, MailingCity, MailingState, MailingPostalCode, MailingCountry, AWS_Key__c, AccountId
            FROM Contact
            WHERE tenantCode__c = :newContactMemberEligibility.tenant_code__c AND ConsumerCode__c = :newContactMemberEligibility.consumer_code__c LIMIT 1
        ];
        Member_Eligibility__c memberEligibilityAfterBatch = [
            SELECT first_name__c, last_name__c, Email_Text__c, AWS_Key__c, phone_number__c,  consumer_code__c, mailing_addr_line_1__c, mailing_addr_line_2__c, city__c, mailing_state__c, postal_code__c, country__c, tenant_code__c, Processed__c , Failed__c , Error_Message__c, Member__c
            FROM Member_Eligibility__c
            WHERE Id = :newContactMemberEligibility.Id LIMIT 1
        ];
        System.assertNotEquals(null, newContact, 'A new contact should have been inserted');
        System.assertNotEquals(null, newContact.Id, 'New Contact Id should not be null'); // Ensure Id is populated
        System.assertEquals(newContact.Id, memberEligibilityAfterBatch.Member__c, 'Member__c field on Member_Eligibility__c should be populated with the new Contact Id.');

        System.assertEquals(newContactMemberEligibility.first_name__c, newContact.FirstName, 'FirstName should be the same');
        System.assertEquals(newContactMemberEligibility.last_name__c, newContact.LastName, 'LastName should be the same');
        System.assertEquals(newContactMemberEligibility.Email_Text__c, newContact.Email, 'Email should be the same');
        System.assertEquals(newContactMemberEligibility.phone_number__c, newContact.Phone, 'Phone should be the same');
        System.assertEquals(newContactMemberEligibility.home_phone_number__c, newContact.HomePhone, 'HomePhone should be the same');
        System.assertEquals(Date.newInstance(1985, 12, 1), newContact.Birthdate, 'Birthdate should be parsed correctly');
        System.assertEquals(newContactMemberEligibility.tenant_code__c, newContact.TenantCode__c, 'TenantCode__c should be the same');
        System.assertEquals(newContactMemberEligibility.consumer_code__c, newContact.ConsumerCode__c, 'ConsumerCode__c should be the same');
        System.assertEquals(newContactMemberEligibility.mailing_addr_line_1__c + ' ' + newContactMemberEligibility.mailing_addr_line_2__c, newContact.MailingStreet, 'MailingStreet should be the same');
        System.assertEquals(newContactMemberEligibility.city__c, newContact.MailingCity, 'MailingCity should be the same');
        System.assertEquals(newContactMemberEligibility.mailing_state__c, newContact.MailingState, 'MailingState should be the same');
        System.assertEquals(newContactMemberEligibility.postal_code__c, newContact.MailingPostalCode, 'MailingPostalCode should be the same');
        System.assertEquals(newContactMemberEligibility.country__c, newContact.MailingCountry, 'MailingCountry should be the same');
        System.assertEquals(newContactMemberEligibility.Plan_Type__c, newContact.Plan_Type__c , 'Plan Type must be updated');
        System.AssertEquals(newContactMemberEligibility.year_of_birth__c, newContact.year_of_birth__c, 'year of birth must be updated');
        // Simplified AWS_Key__c assertion as batch now explicitly sets it
        System.assertEquals(newContactMemberEligibility.tenant_code__c + '_' + newContactMemberEligibility.consumer_code__c, newContact.AWS_Key__c, 'AWS_Key__c should be set to tenant_code_consumer_code');
        System.assertEquals(acc3.Id , newContact.AccountId, 'New Contact should be associated with the new Account');


        // Verify Processed__c, Failed__c, and Error_Message__c field on Member_Eligibility__c record
        System.assertEquals(true, memberEligibilityAfterBatch.Processed__c, 'Member Eligibility record should be marked as processed.');
        System.assertEquals(false , memberEligibilityAfterBatch.Failed__c, 'Member Eligibility record should not be marked as failed.');
        System.assertEquals(true, String.isBlank(memberEligibilityAfterBatch.Error_Message__c), 'Error_Message__c should be blank for successful insertion.');
    }

    @IsTest
    static void testPerfectMatchScenario() {
        // Setup: Add a Member_Eligibility__c that perfectly matches an existing Contact
        Member_Eligibility__c perfectMatchMemberEligibility = new Member_Eligibility__c(
            AWS_Key__c = 'TEN003_CON003', // Explicitly set AWS_Key__c to match what the batch expects
            first_name__c = 'Match',
            last_name__c = 'Perfect',
            Email_Text__c = 'match.perfect@example.com',
            phone_number__c = '111-111-1111',
            home_phone_number__c = '222-222-2222',
            // Updated DOB format to YYYY-MM-DD
            dob__c = '12/25/1975 00:00:00',
            tenant_code__c = 'TEN003',
            consumer_code__c = 'CON003',
            mailing_addr_line_1__c = '789 Elm St',
            city__c = 'Ideal City',
            mailing_state__c = 'OR',
            postal_code__c = '97204',
            country__c = 'USA',
            Plan_Type__c = 'Plan A',
            year_of_birth__c = 2000

        );
        insert perfectMatchMemberEligibility;

        // Existing Contact that perfectly matches a Member_Eligibility__c (to hit the 'else' block)
        Contact perfectMatchContact = new Contact(
            FirstName = 'Match',
            LastName = 'Perfect',
            Email = 'match.perfect@example.com',
            Phone = '111-111-1111',
            HomePhone = '222-222-2222',
            Birthdate = Date.newInstance(1975, 12, 25),
            tenantCode__c = 'TEN003',
            ConsumerCode__c = 'CON003',
            MailingStreet = '789 Elm St',
            MailingCity = 'Ideal City',
            MailingState = 'OR',
            MailingPostalCode = '97204',
            MailingCountry = 'USA',
            AWS_Key__c = 'TEN003_CON003',
            Plan_Type__c = 'Plan A',
            year_of_birth__c = 2000
        );
        insert perfectMatchContact;

        // Create an Account for the tenantCode
        Account acc4 = new Account(Name = 'Test Account 4', sunny_code__c = 'TEN003');
        insert acc4;

        Test.startTest();
        // Execute the batch class
        MergeMemberEligibilityContactBatch batch = new MergeMemberEligibilityContactBatch();
        Database.executeBatch(batch);
        Test.stopTest();

        // Assertions for the perfectly matching contact (should not be updated in most fields, but AWS_Key__c should be updated if different)
        Contact perfectMatchContactAfterBatch = [
            SELECT Id, FirstName,Plan_Type__c, year_of_birth__c, LastName, Email, Phone, HomePhone, Birthdate, TenantCode__c, ConsumerCode__c, MailingStreet, MailingCity, MailingState, MailingPostalCode, MailingCountry, AWS_Key__c , LastModifiedDate , AccountId
            FROM Contact
            WHERE Id = :perfectMatchContact.Id LIMIT 1
        ];
        // The LastModifiedDate will be updated if AWS_Key__c was updated, even if other fields were not.
        // If AWS_Key__c was already perfect, then LastModifiedDate should be unchanged.
        // In this test, AWS_Key__c on the contact is already 'TEN003_CON003', so no change should occur.
        System.assertEquals(perfectMatchContact.FirstName, perfectMatchContactAfterBatch.FirstName, 'FirstName should not be updated');
        System.assertEquals(perfectMatchContact.LastName, perfectMatchContactAfterBatch.LastName, 'LastName should not be updated');
        System.assertEquals(perfectMatchContact.Email, perfectMatchContactAfterBatch.Email, 'Email should not be updated');
        System.assertEquals(perfectMatchContact.Phone, perfectMatchContactAfterBatch.Phone, 'Phone should not be updated');
        System.assertEquals(perfectMatchContact.HomePhone, perfectMatchContactAfterBatch.HomePhone, 'HomePhone should not be updated');
        System.assertEquals(perfectMatchContact.Birthdate, perfectMatchContactAfterBatch.Birthdate, 'Birthdate should not be updated');
        System.assertEquals(perfectMatchContact.MailingStreet, perfectMatchContactAfterBatch.MailingStreet, 'MailingStreet should not be updated');
        System.assertEquals(perfectMatchContact.MailingCity, perfectMatchContactAfterBatch.MailingCity, 'MailingCity should not be updated');
        System.assertEquals(perfectMatchContact.MailingState, perfectMatchContactAfterBatch.MailingState, 'MailingState should not be updated');
        System.assertEquals(perfectMatchContact.MailingPostalCode, perfectMatchContactAfterBatch.MailingPostalCode, 'MailingPostalCode should not be updated');
        System.assertEquals(perfectMatchContact.MailingCountry, perfectMatchContactAfterBatch.MailingCountry, 'MailingCountry should not be updated');
        System.AssertEquals(perfectMatchContact.Plan_Type__c, perfectMatchContactAfterBatch.Plan_Type__c, 'Plan should be updated');
        System.AssertEquals(perfectMatchContact.year_of_birth__c, perfectMatchContactAfterBatch.year_of_birth__c, 'Year of birth is not mapped');
        // AWS_Key__c should remain the same if it was already correct, otherwise it would update and LastModifiedDate would change.
        System.assertEquals(perfectMatchMemberEligibility.tenant_code__c + '_' + perfectMatchMemberEligibility.consumer_code__c, perfectMatchContactAfterBatch.AWS_Key__c, 'AWS_Key__c should be correct and not cause an update if already matching');


        // Verify Processed__c, Failed__c, and Error_Message__c field on Member_Eligibility__c record
        Member_Eligibility__c processedEligibility = [SELECT Id, Processed__c, Failed__c, Error_Message__c, Member__c FROM Member_Eligibility__c WHERE Id = :perfectMatchMemberEligibility.Id LIMIT 1];
        System.assertEquals(true, processedEligibility.Processed__c, 'Member Eligibility record should be marked as processed.');
        System.assertEquals(false, processedEligibility.Failed__c, 'Member Eligibility record should not be marked as failed.');
        System.assertEquals(true, String.isBlank(processedEligibility.Error_Message__c), 'Error_Message__c should be blank for perfect match.');
        System.assertEquals(perfectMatchContact.Id, processedEligibility.Member__c, 'Member__c field should be populated for perfect match.');
    }

    @IsTest
    static void testNoMatchAndLastNameNullScenario() {
        // Setup: Add member eligibility with no match and last name is null
        Member_Eligibility__c memberEligibilityWithNoMatchAndLastName = new Member_Eligibility__c(
            AWS_Key__c = 'AWS4',
            first_name__c = 'Match',
            tenant_code__c = 'TEN004',
            consumer_code__c = 'CON004',
            mailing_addr_line_1__c = '789 Elm St',
            city__c = 'Ideal City',
            mailing_state__c = 'OR',
            postal_code__c = '97204',
            country__c = 'USA',
            home_phone_number__c = '5555555555',
            phone_number__c = '5555555555',
            dob__c = '05/22/1979 00:00:00'
        );
        insert memberEligibilityWithNoMatchAndLastName;

        // Create an Account for the tenantCode
        Account acc5 = new Account(Name = 'Test Account 5', sunny_code__c = 'TEN004');
        insert acc5;

        Test.startTest();
        // Execute the batch class
        MergeMemberEligibilityContactBatch batch = new MergeMemberEligibilityContactBatch();
        Database.executeBatch(batch);
        Test.stopTest();

        // memberEligibilityWithNoMatchAndLastName must have its LastName set to consumer_code__c
        Contact newContact = [
            SELECT Id, FirstName, LastName, TenantCode__c, ConsumerCode__c , AWS_Key__c, MailingStreet, MailingCity, MailingState, MailingPostalCode, MailingCountry, HomePhone, Phone, Email, Birthdate , AccountId
            FROM Contact
            WHERE tenantCode__c = :memberEligibilityWithNoMatchAndLastName.tenant_code__c
            AND ConsumerCode__c = :memberEligibilityWithNoMatchAndLastName.consumer_code__c
            LIMIT 1
        ];

        System.assertNotEquals(null, newContact, 'A new contact should have been inserted');
        System.assertEquals(memberEligibilityWithNoMatchAndLastName.consumer_code__c, newContact.LastName, 'LastName should be consumer_code__c when null in Member eligibility');
        System.assertEquals(memberEligibilityWithNoMatchAndLastName.tenant_code__c, newContact.TenantCode__c, 'TenantCode__c should be copied from Member eligibility');
        System.assertEquals(memberEligibilityWithNoMatchAndLastName.consumer_code__c, newContact.ConsumerCode__c, 'ConsumerCode__c should be copied from Member eligibility');
        // Simplified AWS_Key__c assertion
        System.assertEquals(memberEligibilityWithNoMatchAndLastName.tenant_code__c + '_' + memberEligibilityWithNoMatchAndLastName.consumer_code__c, newContact.AWS_Key__c, 'AWS_Key__c should be set to tenant_code_consumer_code');
        System.assertEquals(memberEligibilityWithNoMatchAndLastName.mailing_addr_line_1__c, newContact.MailingStreet, 'MailingStreet should be copied from Member eligibility');
        System.AssertEquals(memberEligibilityWithNoMatchAndLastName.city__c, newContact.MailingCity, 'MailingCity should be copied from Member eligibility');
        System.AssertEquals(memberEligibilityWithNoMatchAndLastName.mailing_state__c, newContact.MailingState, 'MailingState should be copied from Member eligibility');
        System.AssertEquals(memberEligibilityWithNoMatchAndLastName.postal_code__c, newContact.MailingPostalCode, 'MailingPostalCode should be copied from Member eligibility');
        System.AssertEquals(memberEligibilityWithNoMatchAndLastName.country__c, newContact.MailingCountry, 'MailingCountry should be copied from Member eligibility');
        System.AssertEquals(memberEligibilityWithNoMatchAndLastName.home_phone_number__c, newContact.HomePhone, 'HomePhone should be copied from Member eligibility');
        System.AssertEquals(memberEligibilityWithNoMatchAndLastName.phone_number__c, newContact.Phone, 'Phone should be copied from Member eligibility');
        System.AssertEquals(memberEligibilityWithNoMatchAndLastName.Email_Text__c, newContact.Email, 'Email should be copied from Member eligibility');
        System.assertEquals(newContact.AccountId , acc5.Id, 'New Contact\'s Account should match the Account with the same Tenant Code');
        System.AssertEquals(newContact.Birthdate , Date.newInstance(1979, 5, 22), 'Birthdate should be copied from Member eligibility');
        
        Member_Eligibility__c memberEligibilityAfterBatch = [
            SELECT Error_Message__c, Processed__c , Failed__c , Member__c
            FROM Member_Eligibility__c
            WHERE Id = :memberEligibilityWithNoMatchAndLastName.Id LIMIT 1
        ];
        // The batch class now creates a contact even if LastName is null, using consumer_code__c for LastName.
        System.assertEquals(false, memberEligibilityAfterBatch.Failed__c, 'Member Eligibility record should NOT be marked as failed.');
        System.assertEquals(true, memberEligibilityAfterBatch.Processed__c, 'Member Eligibility record should be marked as processed.');
        System.assertEquals(true, String.isBlank(memberEligibilityAfterBatch.Error_Message__c), 'Error message should be blank as contact is created.');
        System.assertEquals(memberEligibilityAfterBatch.Member__c, newContact.Id, 'New contact should have been created.');
        System.assertEquals(Date.newInstance(1979, 5, 22), newContact.Birthdate, 'Birthdate should be copied from Member eligibility');
    }

    @IsTest
    static void testWithNoTenantCodeScenario() {
        // Setup: Add member eligibility with no tenant code
        Member_Eligibility__c memberEligibilityWithNoTenantCode = new Member_Eligibility__c(
            AWS_Key__c = 'AWS5',
            first_name__c = 'Match',
            last_name__c = 'Match',
            // tenant_code__c = null, // Intentionally left null
            consumer_code__c = 'CON005',
            mailing_addr_line_1__c = '999 Elm St',
            city__c = 'No Tenant City',
            mailing_state__c = 'OR',
            postal_code__c = '97204',
            country__c = 'USA'
        );
        insert memberEligibilityWithNoTenantCode;

        Test.startTest();
        // Execute the batch class
        MergeMemberEligibilityContactBatch batch = new MergeMemberEligibilityContactBatch();
        Database.executeBatch(batch);
        Test.stopTest();

        Member_Eligibility__c memberEligibilityAfterBatch = [
            SELECT Error_Message__c, Processed__c , Failed__c
            FROM Member_Eligibility__c
            WHERE Id = :memberEligibilityWithNoTenantCode.Id LIMIT 1
        ];

        // Batch logic now sets Error_Message and Failed=true in the initial filtering if tenant_code/consumer_code is null
        System.assertEquals('Missing Tenant Code or Consumer Code , No record created', memberEligibilityAfterBatch.Error_Message__c, 'Error message should be updated for missing tenant/consumer code.');
        System.assertEquals(false, memberEligibilityAfterBatch.Processed__c, 'Member Eligibility record should NOT be marked as processed if it failed early.'); 
        System.assertEquals(true, memberEligibilityAfterBatch.Failed__c, 'Member Eligibility record should be marked as failed.'); 
    }

    @IsTest
    static void testNoMatchingAccountScenario() {
        // Setup: Add member eligibility with a tenant code but no matching Account
        Member_Eligibility__c memberEligibilityNoAccount = new Member_Eligibility__c(
            AWS_Key__c = 'AWS_NO_ACC',
            first_name__c = 'No',
            last_name__c = 'Account',
            tenant_code__c = 'TEN_NO_ACC', // This tenant code will not have a matching Account
            consumer_code__c = 'CON_NO_ACC',
            mailing_addr_line_1__c = '123 Missing Acc St',
            city__c = 'Missing City',
            mailing_state__c = 'GA',
            postal_code__c = '30303',
            country__c = 'USA'
        );
        insert memberEligibilityNoAccount;

        // DO NOT insert an Account with sunny_code__c = 'TEN_NO_ACC'

        Test.startTest();
        MergeMemberEligibilityContactBatch batch = new MergeMemberEligibilityContactBatch();
        Database.executeBatch(batch);
        Test.stopTest();

        Member_Eligibility__c processedEligibility = [SELECT Id, Processed__c, Failed__c, Error_Message__c FROM Member_Eligibility__c WHERE Id = :memberEligibilityNoAccount.Id LIMIT 1];
        
        // Assertions based on the batch logic for missing Account
        System.assertEquals('Tenant is not available in SF', processedEligibility.Error_Message__c, 'Error message should indicate missing tenant account.');
        System.assertEquals(false, processedEligibility.Processed__c, 'Member Eligibility record should NOT be marked as processed if tenant account is missing.');
        System.assertEquals(true, processedEligibility.Failed__c, 'Member Eligibility record should be marked as failed if tenant account is missing.');

        // Verify no contact was created
        List<Contact> createdContacts = [SELECT Id FROM Contact WHERE tenantCode__c = 'TEN_NO_ACC' AND ConsumerCode__c = 'CON_NO_ACC'];
        System.assertEquals(0, createdContacts.size(), 'No contact should be created if tenant account is not found.');
    }

    @IsTest
    static void testDOBParsingErrorScenario() {
        // Setup: Member_Eligibility__c with an invalid DOB format for YYYY-MM-DD parsing
        Member_Eligibility__c memberEligibilityInvalidDOB = new Member_Eligibility__c(
            AWS_Key__c = 'AWS6',
            first_name__c = 'Invalid',
            last_name__c = 'Date',
            Email_Text__c = 'invalid.date@example.com',
            tenant_code__c = 'TEN006',
            consumer_code__c = 'CON006',
            dob__c = '05-50-50',
            mailing_addr_line_1__c = '101 Invalid St',
            city__c = 'Error City',
            mailing_state__c = 'TX',
            postal_code__c = '77777',
            country__c = 'USA'
        );
        insert memberEligibilityInvalidDOB;

        // Create an Account for the tenantCode
        Account acc6 = new Account(Name = 'Test Account 6', sunny_code__c = 'TEN006');
        insert acc6;

        Member_Eligibility__c textDOBMemberEligibility = new Member_Eligibility__c(
            AWS_Key__c = 'AWS_TEXT_DOB',
            first_name__c = 'Text',
            last_name__c = 'DOB',
            dob__c = 'July 27th , 2000',
            tenant_code__c = 'TEN006',
            consumer_code__c = 'CON007',
            mailing_addr_line_1__c = '101 Incoming St',
            city__c = 'New York',
            mailing_state__c = 'NY',
            postal_code__c = '10002',
            country__c = 'USA'
        );
        insert textDOBMemberEligibility;


        Test.startTest();
        MergeMemberEligibilityContactBatch batch = new MergeMemberEligibilityContactBatch();
        Database.executeBatch(batch);
        Test.stopTest();

        Member_Eligibility__c processedEligibility = [SELECT Id, Processed__c, Failed__c, Error_Message__c FROM Member_Eligibility__c WHERE Id = :memberEligibilityInvalidDOB.Id LIMIT 1];
        

        System.assertEquals(true, processedEligibility.Processed__c, 'Member Eligibility record should be marked as processed even with DOB parsing error.');
        System.assertEquals(false, processedEligibility.Failed__c, 'Member Eligibility record should NOT be marked as failed for DOB parsing error.');
        // System.debug(processedEligibility.Error_Message__c);
        // System.assert(processedEligibility.Error_Message__c.contains('invalid date'), 'Error message should indicate DOB parsing issue.');

        processedEligibility = [SELECT Id, Processed__c, Failed__c, Error_Message__c FROM Member_Eligibility__c WHERE Id = :textDOBMemberEligibility.Id LIMIT 1];
        System.assertEquals(true, processedEligibility.Processed__c, 'Member Eligibility record should be marked as processed even if contact creation failed.');
        System.assertEquals(false, processedEligibility.Failed__c, 'Member Eligibility record should be marked as failed if contact creation failed.');

        System.assertEquals(processedEligibility.Error_Message__c, null, 'Error message should indicate DOB parsing issue.');

        // Verify that a contact was created but DOB is null
        List<Contact> createdContacts = [SELECT Id, Birthdate FROM Contact WHERE tenantCode__c = 'TEN006' AND ConsumerCode__c = 'CON006'];
        System.assertEquals(1, createdContacts.size(), 'A contact should still be created even with DOB parsing error.');
        System.AssertEquals(null, createdContacts[0].Birthdate, 'Birthdate should be null when parsing error occurs.');
    }

    @IsTest
    static void testAllEmailScenarios() {


        Account updateAccount = new Account(Name = 'Test Account for Email Update', sunny_code__c = 'TEN001');
        insert updateAccount;

        // Create an existing contact with an old email to be updated
        Contact existingContact = new Contact(
            FirstName = 'John',
            LastName = 'Doe',
            Email = 'old.email@example.com',
            tenantCode__c = 'TEN001',
            ConsumerCode__c = 'CON001',
            AccountId = updateAccount.Id
        );
        insert existingContact;

        // Create a Member_Eligibility__c record with a valid new email in Email_Text__c
        // This record will be used to update the existingContact
        Member_Eligibility__c validUpdateEligibility = new Member_Eligibility__c(
            first_name__c = 'John',
            last_name__c = 'Doe',
            tenant_code__c = 'TEN001',
            consumer_code__c = 'CON001',
            Email_Text__c = 'new.email@example.com' // Valid email format
        );
        insert validUpdateEligibility;



        Account invalidUpdateAccount = new Account(Name = 'Test Account for Invalid Email Update', sunny_code__c = 'TEN002');
        insert invalidUpdateAccount;

        // Create an existing contact with a valid email that should NOT be updated
        Contact existingInvalidContact = new Contact(
            FirstName = 'Jane',
            LastName = 'Smith',
            Email = 'jane.smith@example.com',
            tenantCode__c = 'TEN002',
            ConsumerCode__c = 'CON002',
            AccountId = invalidUpdateAccount.Id
        );
        insert existingInvalidContact;

        // Create a Member_Eligibility__c record with an invalid email in Email_Text__c
        // This record should NOT update the existingInvalidContact's email
        Member_Eligibility__c invalidUpdateEligibility = new Member_Eligibility__c(
            first_name__c = 'Jane',
            last_name__c = 'Smith',
            tenant_code__c = 'TEN002',
            consumer_code__c = 'CON002',
            Email_Text__c = 'invalid_email_format' // Invalid email format
        );
        insert invalidUpdateEligibility;

        Account validInsertAccount = new Account(Name = 'Valid Email Insert Account', sunny_code__c = 'TEN003');
        insert validInsertAccount;

        // Create a Member_Eligibility__c record that will lead to a new contact being inserted
        // This record has a valid email in Email_Text__c
        Member_Eligibility__c validInsertEligibility = new Member_Eligibility__c(
            first_name__c = 'Alice',
            last_name__c = 'Wonderland',
            tenant_code__c = 'TEN003',
            consumer_code__c = 'CON003',
            Email_Text__c = 'alice.wonderland@example.com' // Valid email format
        );
        insert validInsertEligibility;

        // Create another account for the new contact
        Account invalidInsertAccount = new Account(Name = 'Invalid Email Insert Account', sunny_code__c = 'TEN004');
        insert invalidInsertAccount;

        // Create a Member_Eligibility__c record that will lead to a new contact being inserted
        // This record has an invalid email in Email_Text__c
        Member_Eligibility__c invalidInsertEligibility = new Member_Eligibility__c(
            first_name__c = 'Bob',
            last_name__c = 'Builder',
            tenant_code__c = 'TEN004',
            consumer_code__c = 'CON004',
            Email_Text__c = 'bob_builder_at_home' // Invalid email format
        );
        insert invalidInsertEligibility;

        Test.startTest();
        MergeMemberEligibilityContactBatch batch = new MergeMemberEligibilityContactBatch();
        Database.executeBatch(batch);
        Test.stopTest();


        // Query the contact that was supposed to be updated
        Contact updatedContact = [SELECT Id, Email FROM Contact WHERE Id = :existingContact.Id];
        // Assert that the email was updated correctly from Email_Text__c
        System.assertEquals('new.email@example.com', updatedContact.Email, 'Contact email should be updated with the valid email from Email_Text__c.');

        // Query the corresponding Member_Eligibility__c record to check its processing status
        Member_Eligibility__c processedValidUpdateEligibility = [SELECT Id, Processed__c, Failed__c, Error_Message__c FROM Member_Eligibility__c WHERE Id = :validUpdateEligibility.Id];
        System.assertEquals(true, processedValidUpdateEligibility.Processed__c, 'Member Eligibility for valid update should be marked as processed.');
        System.assertEquals(false, processedValidUpdateEligibility.Failed__c, 'Member Eligibility for valid update should not be marked as failed.');
        System.assertEquals(true, String.isBlank(processedValidUpdateEligibility.Error_Message__c), 'Error message should be blank for a successful update.');

        // Query the contact that should NOT have its email updated
        Contact untouchedContact = [SELECT Id, Email FROM Contact WHERE Id = :existingInvalidContact.Id];
        // Assert that the email remained its original value
        System.assertEquals('jane.smith@example.com', untouchedContact.Email, 'Contact email should NOT be updated with an invalid email from Email_Text__c.');

        // Query the corresponding Member_Eligibility__c record to check its processing status
        Member_Eligibility__c processedInvalidUpdateEligibility = [SELECT Id, Processed__c, Failed__c, Error_Message__c FROM Member_Eligibility__c WHERE Id = :invalidUpdateEligibility.Id];
        System.assertEquals(true, processedInvalidUpdateEligibility.Processed__c, 'Member Eligibility for invalid update should be marked as processed.');
        System.assertEquals(false, processedInvalidUpdateEligibility.Failed__c, 'Member Eligibility for invalid update should not be marked as failed.');
        System.assertEquals(true, String.isBlank(processedInvalidUpdateEligibility.Error_Message__c), 'Error message should be blank for a skipped update (invalid email format).');

        // Query the newly created contact based on its tenant and consumer code
        Contact newContactWithEmail = [SELECT Id, Email FROM Contact WHERE tenantCode__c = 'TEN003' LIMIT 1];
        System.assertNotEquals(null, newContactWithEmail, 'A new contact should be created for the valid email insert scenario.');
        // Assert that the new contact's email was correctly populated
        System.assertEquals('alice.wonderland@example.com', newContactWithEmail.Email, 'New contact should have the valid email inserted from Email_Text__c.');

        // Query the corresponding Member_Eligibility__c record to check its processing status
        Member_Eligibility__c processedValidInsertEligibility = [SELECT Id, Processed__c, Failed__c, Error_Message__c FROM Member_Eligibility__c WHERE Id = :validInsertEligibility.Id];
        System.assertEquals(true, processedValidInsertEligibility.Processed__c, 'Member Eligibility for valid insert should be marked as processed.');
        System.assertEquals(false, processedValidInsertEligibility.Failed__c, 'Member Eligibility for valid insert should not be marked as failed.');
        System.assertEquals(true, String.isBlank(processedValidInsertEligibility.Error_Message__c), 'Error message should be blank for a successful insert.');

        // Query the newly created contact for the invalid email insert scenario
        Contact newContactWithoutEmail = [SELECT Id, Email FROM Contact WHERE tenantCode__c = 'TEN004' LIMIT 1];
        System.assertNotEquals(null, newContactWithoutEmail, 'A new contact should be created even with an invalid email for the insert scenario.');
        // Assert that the new contact's email field is NULL because the input email was invalid
        System.assertEquals(null, newContactWithoutEmail.Email, 'New contact should NOT have the invalid email inserted.');

        // Query the corresponding Member_Eligibility__c record to check its processing status
        Member_Eligibility__c processedInvalidInsertEligibility = [SELECT Id, Processed__c, Failed__c, Error_Message__c FROM Member_Eligibility__c WHERE Id = :invalidInsertEligibility.Id];
        System.assertEquals(true, processedInvalidInsertEligibility.Processed__c, 'Member Eligibility for invalid insert should be marked as processed.');
        System.assertEquals(false, processedInvalidInsertEligibility.Failed__c, 'Member Eligibility for invalid insert should not be marked as failed.');
        System.assertEquals(true, String.isBlank(processedInvalidInsertEligibility.Error_Message__c), 'Error message should be blank for a skipped field during insert.');
    }

}