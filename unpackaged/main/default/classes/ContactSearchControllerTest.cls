@isTest
public class ContactSearchControllerTest {

    // Helper method to create test contacts
    static void createTestContacts() {
        List<Contact> contacts = new List<Contact>{
            new Contact(
                FirstName = 'John', LastName = 'Doe',
                Phone     = '1234567890',
                Email     = 'john.doe@example.com',
                MailingPostalCode = '10001'
            ),
            new Contact(
                FirstName = 'Jane', LastName = 'Doe',
                Phone     = '0987654321',
                Email     = 'jane.doe@example.com',
                MailingPostalCode = '10002'
            ),
            new Contact(
                FirstName = 'Jack', LastName = 'Smith',
                Phone     = '1112233445',
                Email     = 'jack.smith@example.com',
                MailingPostalCode = '20001'
            ),
            new Contact(
                FirstName = 'Jill', LastName = 'Johnson',
                Phone     = '5551234567',
                Email     = 'jill.johnson@example.com',
                MailingPostalCode = '20002'
            )
        };
        insert contacts;
    }

    @isTest static void testSearchByZipCode() {
        createTestContacts();
        Test.startTest();
        List<Contact> results = ContactSearchController.searchContacts('', '', '2000');
        Test.stopTest();
        System.assertEquals(2, results.size(), 'Postal codes “20001” and “20002” both match “2000” prefix');
    }

    

    @isTest static void testNoResults() {
        createTestContacts();
        Test.startTest();
        List<Contact> results = ContactSearchController.searchContacts('Nonexistent', 'Person', '99999');
        Test.stopTest();
        System.assertEquals(0, results.size(), 'No contacts should match these criteria');
    }
}