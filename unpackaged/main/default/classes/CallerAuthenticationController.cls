public with sharing class CallerAuthenticationController {
    
    @AuraEnabled(cacheable=true)
    public static Map<String, String> getCallerInfo(String contactId) {
        // Query the Contact record based on Contact ID
        Contact contact = [SELECT FirstName, LastName, Birthdate, Email, Phone, Member_ID__c, Member_Type__c, Eligibility_Start__c, Eligibility_End__c, MobilePhone, MailingStreet, MailingCity, MailingState, MailingPostalCode, MailingCountry
                           FROM Contact WHERE Id = :contactId LIMIT 1];

        // Initialize the Map to store the caller's details
        Map<String, String> callerInfo = new Map<String, String>();
        
        // Populate the map with the contact details
        callerInfo.put('firstName', contact.FirstName);
        callerInfo.put('lastName', contact.LastName);
        callerInfo.put('dob', contact.Birthdate != null ? contact.Birthdate.format() : ''); // Handle null Birthdate
        callerInfo.put('email', contact.Email);
        callerInfo.put('mobilePhone', contact.Phone != null ? contact.Phone : contact.MobilePhone); // Use MobilePhone if Phone is null
        
        // Formatting the Date fields (Eligibility dates)
        callerInfo.put('eligibilityStart', contact.Eligibility_Start__c != null ? String.valueOf(contact.Eligibility_Start__c) : '');
        callerInfo.put('eligibilityEnd', contact.Eligibility_End__c != null ? String.valueOf(contact.Eligibility_End__c) : '');

        // Concatenate the Mailing Address fields
        callerInfo.put('address', (contact.MailingStreet != null ? contact.MailingStreet : '') + ', ' +
                                      (contact.MailingCity != null ? contact.MailingCity : '') + ', ' + 
                                      (contact.MailingState != null ? contact.MailingState : '') + ' ' + 
                                      (contact.MailingPostalCode != null ? contact.MailingPostalCode : '') + ', ' + 
                                      (contact.MailingCountry != null ? contact.MailingCountry : ''));

        // Hardcoded rewards information (under eligibility)
        callerInfo.put('rewards', '100 Points');  // Hardcoded rewards value

        return callerInfo;
    }
    @AuraEnabled(cacheable=true)
    public static ContactInfoWrapper getCallerInfo1(Id contactId) {
        Contact c = [
            SELECT FirstName,
                   LastName
                  , Birthdate
                  , MailingStreet
                  , MailingCity
                  , MailingState
                  , MailingPostalCode
                  , MailingCountry
              FROM Contact
             WHERE Id = :contactId
             LIMIT 1
        ];
        
        ContactInfoWrapper info = new ContactInfoWrapper();
        info.lastName = c.FirstName+' '+c.LastName;
        info.dob      = c.Birthdate   != null ? c.Birthdate.format() : '';
        info.address  = buildAddress(
            c.MailingStreet, 
            c.MailingCity, 
            c.MailingState, 
            c.MailingPostalCode, 
            c.MailingCountry
        );
        return info;
    }
    
    private static String buildAddress(
        String street, 
        String city, 
        String state, 
        String postal, 
        String country
    ) {
        List<String> parts = new List<String>();
        if (street   != null) parts.add(street);
        if (city     != null) parts.add(city);
        if (state    != null) parts.add(state);
        if (postal   != null) parts.add(postal);
        if (country  != null) parts.add(country);
        return String.join(parts, ', ');
    }
    
    public class ContactInfoWrapper {
        @AuraEnabled public String lastName;
        @AuraEnabled public String dob;
        @AuraEnabled public String address;
    }

}