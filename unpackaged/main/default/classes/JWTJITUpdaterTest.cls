@IsTest
private class JWTJITUpdaterTest {
    
    @IsTest
    static void testUpdateUser() {
        // Create a unique username for the test
        String uniqueUserName = 'testuser_' + System.currentTimeMillis() + '@example.com';

        Profile p = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];
        User u = new User(
            FirstName = 'Test',
            LastName = 'User',
            Alias = 'tuser',
            Email = uniqueUserName,
            Username = uniqueUserName,
            FederationIdentifier = uniqueUserName, // required for JIT
            CommunityNickname = 'tuser' + System.currentTimeMillis(),
            ProfileId = p.Id,
            TimeZoneSidKey = 'America/New_York',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US'
        );
        insert u;

        // Simulate SAML attributes map
        Map<String, String> attributes = new Map<String, String>{
            'InternalJWT' => 'sample.jwt.token'
        };

        // Call updateUser()
        JWTJITUpdater updater = new JWTJITUpdater();
        updater.updateUser(
            u.Id,                 // userId
            null,                 // samlSsoProviderId
            null,                 // communityId
            null,                 // portalId
            u.FederationIdentifier,
            attributes,
            'samlSubjectValue'
        );

        // Verify JWT_Token__c was updated
        User updated = [SELECT JWT_Token__c FROM User WHERE Id = :u.Id];
        System.assertEquals('sample.jwt.token', updated.JWT_Token__c, 'JWT_Token__c should match the InternalJWT attribute value');
    }

    @IsTest
    static void testCreateUserThrowsException() {
        JWTJITUpdater updater = new JWTJITUpdater();

        Boolean exceptionThrown = false;
        try {
            updater.createUser(
                null, null, null, 'fedIdValue',
                new Map<String, String>(),
                'samlSubjectValue'
            );
        } catch (System.UnsupportedOperationException e) {
            exceptionThrown = true;
            System.assert(e.getMessage().contains('JIT user creation not supported.'), 'Exception message should be correct');
        }
        System.assertEquals(true, exceptionThrown, 'Expected UnsupportedOperationException to be thrown');
    }
}