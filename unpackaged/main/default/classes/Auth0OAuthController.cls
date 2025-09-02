public with sharing class Auth0OAuthController {

    @RemoteAction
    public static String exchangeAndStoreJwt(String code) {
        if (String.isBlank(code)) return 'No code received';

        String token = exchangeCodeForToken(code);
        System.debug('token===>'+token);
        if (token == null) return 'Token exchange failed';

        String jwt;
        try {
            jwt = getJwtFromAdminLogin(token);
            System.debug('jwt===>'+jwt);
        } catch (Exception e) {
            return 'JWT fetch failed: ' + e.getMessage();
        }

        try {
            JWTTokenHelper.storeJWT(jwt);
        } catch (Exception e) {
            return 'JWT store failed: ' + e.getMessage();
        }

        return 'JWT stored successfully';
    }

    // Allow mocking of config during tests
    private static Auth0_Config__mdt getConfig() {
        if (Test.isRunningTest()) {
            Auth0_Config__mdt dummy = new Auth0_Config__mdt(
                Client_ID__c      = 'testClientId',
                Client_Secret__c  = 'testSecret',
                Redirect_URI__c   = 'https://test.salesforce.com/apex/Auth0Callback',
                Token_Endpoint__c = 'https://test.auth0.com/oauth/token'
            );
            return dummy;
        }

        return [
            SELECT Client_ID__c, Client_Secret__c, Redirect_URI__c, Token_Endpoint__c
            FROM Auth0_Config__mdt
            WHERE DeveloperName = 'Auth0_details'
            LIMIT 1
        ];
    }

    private static String exchangeCodeForToken(String code) {
        Auth0_Config__mdt config = getConfig();

        HttpRequest req = new HttpRequest();
        req.setEndpoint(config.Token_Endpoint__c);
        req.setMethod('POST');
        req.setHeader('Content-Type', 'application/json');

        Map<String, Object> body = new Map<String, Object>{
            'grant_type'    => 'authorization_code',
            'client_id'     => config.Client_ID__c,
            'client_secret' => config.Client_Secret__c,
            'code'          => code,
            'redirect_uri'  => config.Redirect_URI__c
        };

        req.setBody(JSON.serialize(body));
        HttpResponse res = new Http().send(req);

        if (res.getStatusCode() != 200) return null;

        Map<String, Object> tokenResp = (Map<String, Object>) JSON.deserializeUntyped(res.getBody());
        return (String) tokenResp.get('access_token');
    }

    private static String getJwtFromAdminLogin(String accessToken) {
        // Pull from current User
        User me = [
            SELECT Id, ConsumerCode__c, TenantCode__c
            FROM User
            WHERE Id = :UserInfo.getUserId()
            LIMIT 1
        ];
        if (String.isBlank(me.ConsumerCode__c) || String.isBlank(me.TenantCode__c)) {
            throw new CalloutException(
                'Admin login failed: current user is missing ConsumerCode__c or TenantCode__c.'
            );
        }
        // Build request payload expected by the updated endpoint
        Map<String,Object> body = new Map<String,Object>{
            'tenantCode'   => me.TenantCode__c,
            'consumerCode' => me.ConsumerCode__c,
            'isSSOUser'    => true
        };
        HttpRequest req = new HttpRequest();
        req.setEndpoint('https://admin-bff-api.sunnyrewards.com/api/v1/admin-login');
        req.setMethod('POST');
        req.setHeader('Authorization', 'Bearer ' + accessToken);
        req.setHeader('Content-Type', 'application/json');
        req.setTimeout(20000);
        req.setBody(JSON.serialize(body));

        HttpResponse res = new Http().send(req);
        if (res.getStatusCode() != 200) {
            throw new CalloutException('Admin login failed: ' + res.getBody());
        }

        Map<String, Object> result = (Map<String, Object>) JSON.deserializeUntyped(res.getBody());
        return (String) result.get('jwt');
    }

    @AuraEnabled(cacheable=true)
    public static Map<String, String> getAuthConfig() {
        if (Test.isRunningTest()) {
            return new Map<String, String>{
                'authUrlBase' => 'https://test.auth0.com/authorize',
                'clientId'    => 'testClientId',
                'redirectUri' => 'https://test.salesforce.com/apex/Auth0Callback',
                'audience'    => 'https://test.auth0.com/api'
            };
        }

        Auth0_Config__mdt config = [
            SELECT Auth_URL_Base__c, Client_ID__c, Redirect_URI__c, Auth_Audience__c
            FROM Auth0_Config__mdt
            WHERE DeveloperName = 'Auth0_details'
            LIMIT 1
        ];

        return new Map<String, String>{
            'authUrlBase'  => config.Auth_URL_Base__c,
            'clientId'     => config.Client_ID__c,
            'redirectUri'  => config.Redirect_URI__c,
            'audience'     => config.Auth_Audience__c
        };
    }
}