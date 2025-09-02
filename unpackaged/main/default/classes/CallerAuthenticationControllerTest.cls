@isTest
public class CallerAuthenticationControllerTest {
    
    @isTest
    static void testGetCallerInfo() {
        // Create a test Contact record
        Contact testContact = new Contact(
            FirstName = 'Briana',
            LastName = 'Ferrell',
            Email = 'product_uat_1@yopmail.com',
            MobilePhone = '6572944357',
            Birthdate = Date.newInstance(2000, 9, 26),
            MailingStreet = '963 Carlson Road Suite 859',
            MailingCity = 'West Jonathanshire',
            MailingState = 'MA',
            MailingPostalCode = '53023',
            MailingCountry = 'US'
        );
        
        insert testContact;  // Insert the Contact record

        // Use the Contact ID as the memberId for the getCallerInfo method
        String contactId = testContact.Id;

        Test.startTest();
        // Call the Apex method with the Contact ID
        Map<String, String> result = CallerAuthenticationController.getCallerInfo(contactId);
        CallerAuthenticationController.ContactInfoWrapper result1 = CallerAuthenticationController.getCallerInfo1(contactId);
        Test.stopTest();

        // Verify that the result is not null
        System.assertNotEquals(result, null, 'The result should not be null');
        
        // Verify that the data returned from the Apex method matches the Contact fields
        System.assertEquals(result.get('firstName'), 'Briana', 'First Name should be Briana');
        System.assertEquals(result.get('lastName'), 'Ferrell', 'Last Name should be Ferrell');
        System.assertEquals(result.get('email'), 'product_uat_1@yopmail.com', 'Email should be correct');
        
    }
}