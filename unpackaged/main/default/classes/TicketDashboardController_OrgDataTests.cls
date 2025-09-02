@isTest(seeAllData=true)
private class TicketDashboardController_OrgDataTests {
    
    // --------------------------------------------------------
    // 1) saveVoiceCallIntents against a real VoiceCall
    // --------------------------------------------------------
    @isTest static void testSaveVoiceCallAgainstReal() {
        VoiceCall realVc = [
            SELECT Id, RelatedRecordId
            FROM VoiceCall
            WHERE RelatedRecordId != null
            ORDER BY CallEndDateTime DESC NULLS LAST, CreatedDate DESC
            LIMIT 1
        ];
        System.assertNotEquals(null, realVc, 'Need a real VoiceCall in the org');
        System.assertNotEquals(null, realVc.RelatedRecordId, 'VoiceCall must be tied to a Contact');

        // NOTE: add the 9th param = callResolution
        Id updatedId = TicketDashboardController.saveVoiceCallIntents(
            realVc.RelatedRecordId,
            'RealNotes','A','B','C','a','b','c',
            'Resolved – Info Provided'
        );
        System.assertNotEquals(null, updatedId, 'Expected updated VoiceCall Id');

        // Re-query and assert fields
        VoiceCall updated = [
            SELECT Id, Description, Primary_Intent_A__c, Primary_Intent_B__c, Primary_Intent_C__c,
                   Secondary_Intent_A__c, Secondary_Intent_B__c, Secondary_Intent_C__c, CallResolution
            FROM VoiceCall
            WHERE Id = :updatedId
        ];
        System.assertEquals('RealNotes', updated.Description);
        System.assertEquals('A', updated.Primary_Intent_A__c);
        System.assertEquals('B', updated.Primary_Intent_B__c);
        System.assertEquals('C', updated.Primary_Intent_C__c);
        System.assertEquals('a', updated.Secondary_Intent_A__c);
        System.assertEquals('b', updated.Secondary_Intent_B__c);
        System.assertEquals('c', updated.Secondary_Intent_C__c);
        System.assertEquals('Resolved – Info Provided', updated.CallResolution);
    }
    
    // --------------------------------------------------------
    // 2) saveMessagingSessionIntents against a real session
    // --------------------------------------------------------
    @isTest static void testSaveSessionAgainstReal() {
        MessagingSession realMs = [
            SELECT Id
            FROM MessagingSession
            WHERE EndUserContactId != null
            ORDER BY EndTime DESC NULLS LAST, CreatedDate DESC
            LIMIT 1
        ];
        System.assertNotEquals(null, realMs, 'Need a real MessagingSession in the org');

        // NOTE: add the 9th param = sessionResolution
        Id updated = TicketDashboardController.saveMessagingSessionIntents(
            realMs.Id,
            'RealChat','X','Y','Z','x','y','z',
            'Resolved – Info Provided'
        );
        System.assertEquals(realMs.Id, updated, 'Method returns the same MessagingSession Id');

        // Re-query and assert fields
        MessagingSession msAfter = [
            SELECT Id, CSR_Notes__c, Primary_Intent_A__c, Primary_Intent_B__c, Primary_Intent_C__c,
                   Secondary_Intent_A__c, Secondary_Intent_B__c, Secondary_Intent_C__c, Note_Status__c
            FROM MessagingSession
            WHERE Id = :realMs.Id
        ];
        System.assertEquals('RealChat', msAfter.CSR_Notes__c);
        System.assertEquals('X', msAfter.Primary_Intent_A__c);
        System.assertEquals('Y', msAfter.Primary_Intent_B__c);
        System.assertEquals('Z', msAfter.Primary_Intent_C__c);
        System.assertEquals('x', msAfter.Secondary_Intent_A__c);
        System.assertEquals('y', msAfter.Secondary_Intent_B__c);
        System.assertEquals('z', msAfter.Secondary_Intent_C__c);
        System.assertEquals('Resolved – Info Provided', msAfter.Note_Status__c);
    }
    
    // --------------------------------------------------------
    // 3) createCaseFromSession against a real session
    // --------------------------------------------------------
    @isTest static void testCreateCaseFromRealSession() {
        MessagingSession realMs = [
            SELECT Id, EndUserContactId
            FROM MessagingSession
            WHERE EndUserContactId != null
            ORDER BY EndTime DESC NULLS LAST, CreatedDate DESC
            LIMIT 1
        ];
        System.assertNotEquals(null, realMs, 'Need a real MessagingSession in the org');
        System.assertNotEquals(null, realMs.EndUserContactId, 'Session needs an EndUserContactId');

        Case cs = TicketDashboardController.createCaseFromSession(
            realMs.Id,
            'Desc','T2','Working',
            'PA','PB','PC','SA','SB','SC','FLAGSESSION'
        );
        System.assertEquals(realMs.Id, cs.Messaging_Session__c);
        System.assertEquals('Chat', cs.Origin);
        System.assertEquals('Working', cs.Status);
        System.assertEquals('PA', cs.Primary_Intent_A__c);
        System.assertEquals('PB', cs.Primary_Intent_B__c);
        System.assertEquals('PC', cs.Primary_Intent_C__c);
        System.assertEquals('SA', cs.Secondary_Intent_A__c);
        System.assertEquals('SB', cs.Secondary_Intent_B__c);
        System.assertEquals('SC', cs.Secondary_Intent_C__c);
        System.assertEquals('FLAGSESSION', cs.Flags__c);
    }
}