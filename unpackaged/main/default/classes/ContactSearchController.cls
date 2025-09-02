public with sharing class ContactSearchController {
    @AuraEnabled(cacheable=true)
    public static List<Contact> searchContacts(
        String firstName,
        String lastName,
        String zipCode
    ) {
        // build LIKE patterns (empty => wildcard)
        String fnPat = '%' + (String.isBlank(firstName) ? '' : String.escapeSingleQuotes(firstName)) + '%';
        String lnPat = '%' + (String.isBlank(lastName)  ? '' : String.escapeSingleQuotes(lastName))  + '%';
        String zpPat = '%' + (String.isBlank(zipCode)   ? '' : String.escapeSingleQuotes(zipCode))   + '%';

        return [
            SELECT Id, Name, Phone, Email, MailingPostalCode
            FROM Contact
            WHERE FirstName       LIKE :fnPat
              AND LastName        LIKE :lnPat
              AND MailingPostalCode LIKE :zpPat
            LIMIT 10
        ];
    }
}