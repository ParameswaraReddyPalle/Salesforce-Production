public with sharing class CreateCaseHelper {
    @AuraEnabled(cacheable=true)
    public static Id getContactId(Id recordId) {
        // Replace Account with your object API name
        // Replace Primary_Contact__c with your custom Contact lookup field
        LiveChatTranscript acc = [SELECT ContactId FROM LiveChatTranscript  WHERE Id = :recordId LIMIT 1];
        return acc.ContactId;
    }
    @AuraEnabled
    public static Id saveChatNote(
        Id     chatId,
        String notes,
        String intent,
        String noteStatus
    ) {
        // find the most recent call for this contact
        LiveChatTranscript chat = [
            SELECT
                Id,
                CSR_Notes__c,
                Intent__c,
                Note_Status__c
              FROM LiveChatTranscript
             WHERE Id = :chatId
             LIMIT 1
        ];
        // always mark source = Phone
        chat.CSR_Notes__c   = notes;
        chat.Intent__c      = intent;
        chat.Note_Status__c = noteStatus;
        update chat;
        return chat.Id;
    }
    // ─── SIMPLE WRAPPER TO SEND TO LWC ──────────────────────────────────────
    public class NoteWrapper {
        @AuraEnabled public Id     id;
        @AuraEnabled public String notes;
        @AuraEnabled public String intent;
        @AuraEnabled public String noteStatus;
        @AuraEnabled public String callEndTime;
        @AuraEnabled public String createdBy;

        public NoteWrapper(LiveChatTranscript vc) {
            this.id           = vc.Id;
            this.notes        = vc.CSR_Notes__c;
            this.intent       = vc.Intent__c;
            this.noteStatus   = vc.Note_Status__c;
            this.callEndTime  = vc.EndTime != null? vc.EndTime.format('M/d/yyyy, h:mm a'): '';
            this.createdBy    = vc.CreatedBy.Name;
        }
    }
     @AuraEnabled(cacheable=true)
    public static List<NoteWrapper> getNotes(Id contactId) {
        // Grab the three most recent VoiceCall records for this Contact (RelatedRecordId)
        List<LiveChatTranscript> calls = [
            SELECT Id,
                   CSR_Notes__c,
                   Intent__c,
                   Note_Status__c,
                   EndTime,
                   CreatedById,
                   CreatedBy.Name
              FROM LiveChatTranscript
             WHERE ContactId = :contactId
          ORDER BY EndTime DESC
             LIMIT 3
        ];
        List<NoteWrapper> out = new List<NoteWrapper>();
        for (LiveChatTranscript vc : calls) {
            out.add(new NoteWrapper(vc));
        }
        return out;
    }
     @AuraEnabled(cacheable=true)
     public static List<Case> getCasesForRecentChat(Id chatId) {
     
      // return all cases linked to that call
      return [
        SELECT Id, CaseNumber, Status, CreatedDate
          FROM Case
         WHERE Chat_Transcript__c	= :chatId
      ORDER BY CreatedDate DESC
      ];
    }
    @AuraEnabled
    public static Case createCase(
        Id     contactId,
        String description,
        String tier,
        String status,
        Id chatId,
        String intent
        
    ) {
        Contact c = [SELECT AccountId FROM Contact WHERE Id = :contactId LIMIT 1];
        
        Case cs = new Case(
            ContactId   = contactId,
            AccountId   = c.AccountId,
            Description = description,
            Type        = tier,
            Status      = status,
            origin = 'Chat',
            Chat_Transcript__c = chatId,
            Intent__c   = intent 
        
        );
        
        insert cs;
        return cs;
    }

}