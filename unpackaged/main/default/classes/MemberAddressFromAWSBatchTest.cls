@IsTest
public class MemberAddressFromAWSBatchTest {

    @IsTest
    static void testMemberAddressCreationSuccess() {
        // Mailing address for this will be updated 
        List<Contact> contacts = new List<Contact>();


        Contact contactWithoutAddress = new Contact(FirstName = 'John', LastName = 'Doe', tenantCode__c = 'TEN001', ConsumerCode__c = 'CON001', AWS_Key__c = 'TEN001_CON001');
        contacts.add(contactWithoutAddress);

        // This address wont be updated
        Contact contactWithAddress = new Contact(
            FirstName = 'Jane', 
            LastName = 'Smith', 
            tenantCode__c = 'TEN002', 
            ConsumerCode__c = 'CON002', 
            AWS_Key__c = 'TEN002_CON002',
            MailingPostalCode = '98765',
            MailingCity = 'Anytown',
            MailingState = 'CA',
            MailingCountry = 'United States'
        );
        contacts.add(contactWithAddress);


        // Contact for a Member_AWS_Address__c that will have no match in the initial query
        contacts.add(new Contact(FirstName = 'Bob', LastName = 'NoMatch', tenantCode__c = 'TEN003', ConsumerCode__c = 'CON003', AWS_Key__c = 'TEN003_CON003'));
        insert contacts;

        // Create a map of AWS_Key__c to Contact Id for easy lookup during assertions
        Map<String, Id> awsKeyToContactIdMap = new Map<String, Id>();
        for(Contact c : contacts) {
            awsKeyToContactIdMap.put(c.AWS_Key__c, c.Id);
        }

        // Create Member_AWS_Address__c records
        List<Member_AWS_Address__c> awsAddresses = new List<Member_AWS_Address__c>();
        
        // Successful match for TEN001_CON001 (Contact John Doe) This address will be updated in teh contact without address
        Member_AWS_Address__c primaryOfWithoutAddress = new Member_AWS_Address__c(
            tenant_code__c = 'TEN001',
            consumer_code__c = 'CON001',
            mailing_addr_line_1__c = '123 Main St',
            mailing_addr_line_2__c = 'Apt 1A',
            city__c = 'Anytown',
            mailing_state__c = 'CA',
            postal_code__c = '90210',
            country__c = 'USA',
            is_primary__c = 'true'
        );
        awsAddresses.add(primaryOfWithoutAddress);
        
        // Another successful match for TEN001_CON001 (Contact John Doe)
        awsAddresses.add(new Member_AWS_Address__c(
            tenant_code__c = 'TEN001',
            consumer_code__c = 'CON001',
            mailing_addr_line_1__c = '456 Side Ave',
            city__c = 'Anytown',
            mailing_state__c = 'CA',
            postal_code__c = '90211',
            country__c = 'USA',
            is_primary__c = 'false'
        ));

        // Successful match for TEN002_CON002 (Contact Jane Smith)
        awsAddresses.add(new Member_AWS_Address__c(
            tenant_code__c = 'TEN002',
            consumer_code__c = 'CON002',
            mailing_addr_line_1__c = '789 Oak Ln',
            mailing_addr_line_2__c = 'Apt B',
            city__c = 'Otherville',
            mailing_state__c = 'NY',
            postal_code__c = '10001',
            country__c = 'USA',
            is_primary__c = 'true'
        ));

        // Member_AWS_Address__c with a key that will NOT have a matching Contact
        // in the initial batch query (as it's not in the `contactList` passed to execute).
        // This record should be marked as failed by the batch.
        awsAddresses.add(new Member_AWS_Address__c(
            tenant_code__c = 'NONEXISTENT', // This tenant/consumer code combination is not in any Contact
            consumer_code__c = 'KEY',
            mailing_addr_line_1__c = '999 Unknown St',
            city__c = 'Nowhere',
            mailing_state__c = 'AZ',
            postal_code__c = '85001',
            country__c = 'USA',
            is_primary__c = 'true'
        ));

        // Member Address mapped with a Contact3
        Member_Address__c memberAddreddToBeDeleted = new Member_Address__c(
            Member__c = awsKeyToContactIdMap.get('TEN003_CON003')
        );        
        insert memberAddreddToBeDeleted;

        insert awsAddresses;

        Test.startTest();
        MemberAddressFromAWSBatch batch = new MemberAddressFromAWSBatch();
        Database.executeBatch(batch);
        Test.stopTest();

        // Query all relevant records after batch execution
        List<Member_Address__c> createdMemberAddresses = [SELECT Id, Member__c, Street_1__c, Is_Primary__c FROM Member_Address__c];
        List<Member_AWS_Address__c> allAwsAddressesAfterBatch = [SELECT Id, Processed__c, Failed__c, Error_Message__c, Member_Address__c, AWS_Key__c, tenant_code__c, consumer_code__c, is_primary__c FROM Member_AWS_Address__c ORDER BY AWS_Key__c];

        // Create a map for easy lookup of created Member_Address__c records by their ID
        Map<Id, Member_Address__c> memberAddressByIdMap = new Map<Id, Member_Address__c>();
        for(Member_Address__c ma : createdMemberAddresses) {
            memberAddressByIdMap.put(ma.Id, ma);
        }

        // Assertions
        System.assertEquals(3, createdMemberAddresses.size(), 'Three Member_Address__c records should have been created for matching AWS Keys.');
        // Check memberAddreddToBeDeleted is deleted
        System.assertEquals(true , [SELECT Id FROM Member_Address__c WHERE Id = :memberAddreddToBeDeleted.Id].isEmpty(), 'memberAddreddToBeDeleted should have been deleted.');
        for (Member_AWS_Address__c awsAdd : allAwsAddressesAfterBatch) {
            Id expectedContactId = awsKeyToContactIdMap.get(awsAdd.AWS_Key__c);

            if (expectedContactId != null) { // This AWS_Key__c had a matching Contact
                System.assertEquals(true, awsAdd.Processed__c, 'Member_AWS_Address__c with AWS_Key ' + awsAdd.AWS_Key__c + ' should be marked as processed.');
                System.assertEquals(false, awsAdd.Failed__c, 'Member_AWS_Address__c with AWS_Key ' + awsAdd.AWS_Key__c + ' should not be marked as failed.');
                System.assertEquals(null, awsAdd.Error_Message__c, 'Error_Message__c for AWS_Key ' + awsAdd.AWS_Key__c + ' should be blank for successful records.');
                System.assertNotEquals(null, awsAdd.Member_Address__c, 'Member_Address__c lookup for AWS_Key ' + awsAdd.AWS_Key__c + ' should be populated.');

                // Retrieve the created Member_Address__c record using the lookup ID from Member_AWS_Address__c
                Member_Address__c createdAddress = memberAddressByIdMap.get(awsAdd.Member_Address__c);
                System.assertNotEquals(null, createdAddress, 'Created Member_Address__c record should exist for AWS_Key: ' + awsAdd.AWS_Key__c);

                // **CRITICAL MAPPING VERIFICATION:**
                // Verify that the created Member_Address__c record's Member__c field points to the correct Contact.
                System.assertEquals(expectedContactId, createdAddress.Member__c, 'Member__c on created Member_Address__c should link to the correct Contact for AWS_Key: ' + awsAdd.AWS_Key__c);

                // Further assertions for data integrity (example for TEN001_CON001 primary address)
                if (awsAdd.AWS_Key__c == 'TEN001_CON001' && awsAdd.is_primary__c.equalsIgnoreCase('true')) {
                    System.assertEquals('123 Main St', createdAddress.Street_1__c, 'Street_1__c should match for primary address of TEN001_CON001');
                    System.assertEquals(true, createdAddress.Is_Primary__c, 'Is_Primary__c should be true for primary address of TEN001_CON001');
                } else if (awsAdd.AWS_Key__c == 'TEN001_CON001' && awsAdd.is_primary__c.equalsIgnoreCase('false')) {
                    System.assertEquals('456 Side Ave', createdAddress.Street_1__c, 'Street_1__c should match for secondary address of TEN001_CON001');
                    System.assertEquals(false, createdAddress.Is_Primary__c, 'Is_Primary__c should be false for secondary address of TEN001_CON001');
                } else if (awsAdd.AWS_Key__c == 'TEN002_CON002' && awsAdd.is_primary__c.equalsIgnoreCase('true')) {
                    System.assertEquals('789 Oak Ln', createdAddress.Street_1__c, 'Street_1__c should match for primary address of TEN002_CON002');
                    System.assertEquals(true, createdAddress.Is_Primary__c, 'Is_Primary__c should be true for primary address of TEN002_CON002');
                }

            } else { // This AWS_Key__c did NOT have a matching Contact in the current batch chunk
                System.assertEquals(false, awsAdd.Processed__c, 'No-match Member_AWS_Address__c with AWS_Key ' + awsAdd.AWS_Key__c + ' should be marked as processed.');
                System.assertEquals(false, awsAdd.Failed__c, 'No-match Member_AWS_Address__c with AWS_Key ' + awsAdd.AWS_Key__c + ' should be marked as failed.');
                System.assertEquals(null,awsAdd.Error_Message__c, 'Error_Message__c for no-match AWS_Key ' + awsAdd.AWS_Key__c + ' should indicate no matching contact.');
                System.assertEquals(null, awsAdd.Member_Address__c, 'Member_Address__c lookup for no-match AWS_Key ' + awsAdd.AWS_Key__c + ' should be null.');
            }
        }
        // Check Address updated
        Contact contactWithoutAddressAfterUpdate = [SELECT Id, MailingStreet, MailingCity, MailingState, MailingPostalCode, MailingCountry FROM Contact WHERE Id = :contactWithoutAddress.Id];
        String mailingStreet;
        if (String.isNotBlank(primaryOfWithoutAddress.mailing_addr_line_1__c)) {
            mailingStreet = primaryOfWithoutAddress.mailing_addr_line_1__c;
        }
        if (String.isNotBlank(primaryOfWithoutAddress.mailing_addr_line_2__c)) {
            mailingStreet += ' ' + primaryOfWithoutAddress.mailing_addr_line_2__c;
        }
        System.assertEquals(contactWithoutAddressAfterUpdate.MailingStreet, mailingStreet, 'Contact MailingStreet should be updated with the primary address of the contact.');
        System.assertEquals(contactWithoutAddressAfterUpdate.MailingCity, primaryOfWithoutAddress.city__c, 'Contact MailingCity should be updated with the primary address of the contact.');
        System.AssertEquals(contactWithoutAddressAfterUpdate.MailingState, primaryOfWithoutAddress.mailing_state__c, 'Contact MailingState should be updated with the primary address of the contact.');
        System.AssertEquals(contactWithoutAddressAfterUpdate.MailingPostalCode, primaryOfWithoutAddress.postal_code__c, 'Contact MailingPostalCode should be updated with the primary address of the contact.');
        System.AssertEquals(contactWithoutAddressAfterUpdate.MailingCountry, primaryOfWithoutAddress.country__c, 'Contact MailingCountry should be updated with the primary address of the contact.');
    }


}