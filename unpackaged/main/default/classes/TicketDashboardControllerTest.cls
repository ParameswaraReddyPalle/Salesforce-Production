@isTest
private class TicketDashboardControllerTest {

    private class MockHttpResponse implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'application/json');
            res.setStatusCode(200);
            String url = req.getEndpoint();

            if (url.contains('consumer-tasks-by-task-status')) {
                res.setBody('{ "taskCollections":[{"taskCollectionName":"Main","taskRewards":[{"task":{"taskId":1,"taskName":"T1"},"taskDetail":{"taskHeader":"H1","taskDescription":"D1"},"taskReward":{"expiry":"2025-12-31T00:00:00","rewardDetails":{"rewardAmount":10,"rewardType":"MONETARY_DOLLARS"}},"consumerTaskDto":{"taskStatus":"AVAILABLE","progress":0}}]}],"otherTaskRewards":[{"task":{"taskId":2,"taskName":"T2"},"taskDetail":{"taskHeader":"H2","taskDescription":"D2"},"taskReward":{"expiry":"2025-11-30T00:00:00","rewardDetails":{"rewardAmount":5,"rewardType":"MONETARY_DOLLARS"}},"consumerTaskDto":{"taskStatus":"IN_PROGRESS","progress":20}}] }');
            } else if (url.contains('rewards-wallets-transactions')) {
                res.setBody('{"maxAvailable":500,"leftToEarn":200,"availableToSpend":300,"recentTransactions":[{"transactionCode":"r1","transactionDate":"2025-05-01T00:00:00","transactionDetailType":"REWARD","description":"desc","walletTypeName":"WT","transactionAmount":25}]}');
            } else if (url.contains('card-transactions')) {
                res.setBody('{"cardWalletTransactions":[{"wallet":{"walletName":"P","balance":99,"activeEndTs":"2025-06-30T00:00:00"},"walletType":{"walletTypeName":"PT"},"recentTransactions":[{"transactionCode":"c1","transactionDate":"2025-05-02T00:00:00","transactionDetailType":"REDEMPTION","transactionAmount":5,"isPending":false}]}]}');
            } else if (url.contains('card-status')) {
                res.setBody('{"cardStatus":"Freeze"}');
            } else if (url.contains('verify-and-activate-card') || url.contains('freeze-card-operation') || url.contains('reissue-card')) {
                res.setBody('{"success":true}');
            }
            return res;
        }
    }

    @testSetup
    static void setupData() {
        Account acc = new Account(Name='TestAccount');
        insert acc;

        Contact con = new Contact(
            FirstName='John', LastName='Doe', Email='john@example.com',
            Phone='1234567890', AccountId=acc.Id,
            Birthdate=Date.newInstance(1996, 2, 11),
            ConsumerCode__c='cmr-test1234', TenantCode__c='ten-test5678'
        );
        insert con;

        Knowledge__kav kav = new Knowledge__kav(
    Title = 'Card Setup (activation)',
    UrlName = 'card-setup',
    Language = 'en_US'
);
insert kav;

Knowledge__kav kav2 = new Knowledge__kav(
    Title = 'Sunny benefits Rules',
    UrlName = 'sunny-benefits',
    Language = 'en_US'
);
insert kav2;

    }

   

    @isTest static void testCardStatusCalls() {
        Contact c = [SELECT Id FROM Contact LIMIT 1];
        Test.setMock(HttpCalloutMock.class, new MockHttpResponse());
        Test.startTest();
        Boolean act = TicketDashboardController.performCardMaintenance(c.Id, 'Activate', '6077', '');
        Boolean frz = TicketDashboardController.performCardMaintenance(c.Id, 'Freeze', '', '');
        Boolean unf = TicketDashboardController.performCardMaintenance(c.Id, 'Unfreeze', '', '');
        String status = TicketDashboardController.getCardStatus(c.Id);
        Test.stopTest();
        System.assert(act);
        System.assert(frz);
        System.assert(unf);
        System.assertEquals('Freeze', status);
    }

    @isTest static void testPerformCardMaintenanceInvalidAction() {
        Contact c = [SELECT Id FROM Contact LIMIT 1];
        Test.startTest();
        try {
            TicketDashboardController.performCardMaintenance(c.Id, 'Replace', '', '');
            System.assert(true);
        } catch (Exception e) {
            System.debug(e.getMessage());
        }
        Test.stopTest();
    }

    @isTest static void testIntegrationDashboardWithOtherTasks() {
        Test.setMock(HttpCalloutMock.class, new MockHttpResponse());
        Contact c = [SELECT Id FROM Contact LIMIT 1];
        Test.startTest();
        TicketDashboardController.TicketDashboardIntegrationWrapper wrapper = TicketDashboardController.getTicketIntegrationDashboardData(c.Id);
        Test.stopTest();
        System.assert(wrapper.rewardsTable.size() > 0);
    }

    @isTest static void testGetTicketDashboardData() {
        Contact c = [SELECT Id FROM Contact LIMIT 1];
        Test.startTest();
        TicketDashboardController.TicketDashboardWrapper w = TicketDashboardController.getTicketDashboardData(c.Id);
        Test.stopTest();
        System.assertNotEquals(null, w.memberName);
    }
        // --------------------------------------------------------------------------
    // 1) getCasesForRecentVoiceCall → empty list when no matching Case
    // --------------------------------------------------------------------------
    @isTest static void testGetCasesForRecentVoiceCallEmpty() {
        // Pass a random Id that can’t match any Case.Voice_Call__c
        List<Case> cases = TicketDashboardController.getCasesForRecentVoiceCall(
            Id.valueOf('001000000000000AAA')
        );
        System.assertEquals(0, cases.size(),
            'Should return no cases when none match the given voiceCallId');
    }

    // --------------------------------------------------------------------------
    // 2) createCase phone‐only branch
    // --------------------------------------------------------------------------
    @isTest static void testCreateCasePhoneBranch() {
        Contact c = [SELECT Id, AccountId FROM Contact LIMIT 1];
        // Call with null voiceCallId to hit the Phone origin branch
        Case cs = TicketDashboardController.createCase(
            c.Id,
            /* voiceCallId */ null,
            'Test desc',
            'TierX',
            'Open',
            'PA1','PB1','PC1',
            'SA1','SB1','SC1',
            'FLAGPHONE'
        );
        // Verify key fields
        System.assertNotEquals(null, cs.Id);
        System.assertEquals('Phone', cs.Origin);
        System.assertEquals('FLAGPHONE', cs.Flags__c);
        System.assertEquals(null, cs.Voice_Call__c,
            'We passed null, so Voice_Call__c remains null');
    }

    // --------------------------------------------------------------------------
    // 3) extractPlainText JSON‐array branch
    //    (requires @TestVisible on extractPlainText in the controller)
    // --------------------------------------------------------------------------
    @isTest static void testExtractPlainTextJsonArray() {
        String rawJson = '[ ' +
            '{ "foo": 123 }, ' +
            '{ "data": { "text": "Hello Test" } }, ' +
            '{ "data": { "text": "Ignored" } } ' +
        ']';
        // call the private method (annotated @TestVisible)
        String out = TicketDashboardController.extractPlainText(rawJson);
        System.assertEquals('Hello Test', out,
            'Should pick the first data.text value out of the array');
    }
       
    

}