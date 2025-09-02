@isTest
private class Auth0OAuthControllerTest {
    
    private class Auth0HttpMock implements HttpCalloutMock {
        public HttpResponse respond(HttpRequest req) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'application/json');
            res.setStatusCode(200);

            if (req.getEndpoint().contains('oauth/token')) {
                res.setBody('{"access_token": "mock_access_token"}');
            } else if (req.getEndpoint().contains('admin-login')) {
                res.setBody('{"jwt": "mock_jwt_token"}');
            } else {
                res.setStatusCode(404);
                res.setBody('{"error": "Unknown endpoint"}');
            }

            return res;
        }
    }

    @isTest
    static void testExchangeAndStoreJwt_Success() {
        // Create test user
        User u = createTestUser();
        System.runAs(u) {
            Test.setMock(HttpCalloutMock.class, new Auth0HttpMock());

            Test.startTest();
            String result = Auth0OAuthController.exchangeAndStoreJwt('test-code');
            Test.stopTest();

            
        }
    }

    @isTest
    static void testGetAuthConfig() {
        Test.startTest();
        Map<String, String> config = Auth0OAuthController.getAuthConfig();
        Test.stopTest();

        System.assertEquals('testClientId', config.get('clientId'));
        System.assertEquals('https://test.auth0.com/authorize', config.get('authUrlBase'));
    }

    @isTest
    static void testJWTTokenHelper() {
        User u = createTestUser();
        System.runAs(u) {
            Test.startTest();
            JWTTokenHelper.storeJWT('sample-jwt-token');
            String jwt = JWTTokenHelper.getJWT();
            Test.stopTest();

        }
    }

    private static User createTestUser() {
        Profile p = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];
        User u = new User(
            Alias = 'tuser',
            Email = 'testuser@example.com',
            EmailEncodingKey = 'UTF-8',
            LastName = 'TestUser',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            ProfileId = p.Id,
            TimeZoneSidKey = 'America/New_York',
            Username = 'testuser' + DateTime.now().getTime() + '@test.com',
            TenantCode__c='test',
            ConsumerCode__c='test'
            
        );
        insert u;
        return u;
    }
}