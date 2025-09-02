public with sharing class TicketDashboardController {
    // ─── STANDARD DATA METHODS ────────────────────────────────────────────
    
    private static final String BASE_URL = 'https://admin-bff-api.sunnyrewards.com/api/v1';

    public class VoiceCallFields {
        @AuraEnabled public String primaryA;
        @AuraEnabled public String primaryB;
        @AuraEnabled public String primaryC;
    }
    private static VoiceCall pickVoiceCallForCurrentAgent(Id contactId) {
    Id me = UserInfo.getUserId();

    // 1) Prefer *my* leg, most recent first, within a recent window (tune as needed)
    List<VoiceCall> mine = [
        SELECT Id, CallEndDateTime, CallStartDateTime, CreatedDate
        FROM VoiceCall
        WHERE RelatedRecordId = :contactId
          AND OwnerId         = :me
        ORDER BY CallEndDateTime DESC 
        LIMIT 1
    ];
    if (!mine.isEmpty()) return mine[0];


    // 2) Absolute fallback: latest leg for this contact (covers edge cases)
    List<VoiceCall> anyLeg = [
        SELECT Id, CallEndDateTime, CallStartDateTime, CreatedDate
        FROM VoiceCall
        WHERE RelatedRecordId = :contactId
        ORDER BY CallEndDateTime DESC 
        LIMIT 1
    ];
    return anyLeg.isEmpty() ? null : anyLeg[0];
}
    @AuraEnabled
  public static Id saveVoiceCallIntents(
      Id    contactId,
      String notes,
      String primaryA,
      String primaryB,
      String primaryC,
      String secondaryA,
      String secondaryB,
      String secondaryC,
      String callResolution
  ) {
    VoiceCall target = pickVoiceCallForCurrentAgent(contactId);
    if (target == null) return null;
    // pull the most recent VoiceCall
    VoiceCall vc = new VoiceCall(
        Id                      = target.Id,
        Description             = notes,
        Primary_Intent_A__c     = primaryA,
        Primary_Intent_B__c     = primaryB,
        Primary_Intent_C__c     = primaryC,
        Secondary_Intent_A__c   = secondaryA,
        Secondary_Intent_B__c   = secondaryB,
        Secondary_Intent_C__c   = secondaryC,
        CallResolution          = callResolution
    );
    update vc;
    return vc.Id;
  }
  @AuraEnabled
  public static Id saveMessagingSessionIntents(
    Id sessionId,
    String notes,
    String primaryA,
    String primaryB,
    String primaryC,
    String secondaryA,
    String secondaryB,
    String secondaryC,
    String sessionResolution 
  ) {
    // update the session record directly
    MessagingSession ms = [
      SELECT Id,
             CSR_Notes__c,
             Note_Status__c,
             Primary_Intent_A__c,
             Primary_Intent_B__c,
             Primary_Intent_C__c,
             Secondary_Intent_A__c,
             Secondary_Intent_B__c,
             Secondary_Intent_C__c
        FROM MessagingSession
       WHERE Id = :sessionId
       LIMIT 1
    ];
    
    ms.CSR_Notes__c           = notes;
    ms.Primary_Intent_A__c    = primaryA;
    ms.Primary_Intent_B__c    = primaryB;
    ms.Primary_Intent_C__c    = primaryC;
    ms.Secondary_Intent_A__c  = secondaryA;
    ms.Secondary_Intent_B__c  = secondaryB;
    ms.Secondary_Intent_C__c  = secondaryC;
    ms.Note_Status__c         = sessionResolution;      // if you want to track resolution/status

    update ms;
    return ms.Id;
  }
    @AuraEnabled(cacheable=true)
  public static Id getLatestVoiceCallId(Id contactId) {
    VoiceCall vc = pickVoiceCallForCurrentAgent(contactId);
    return vc == null ? null : vc.Id;
  }
    @AuraEnabled(cacheable=true)
    public static List<Case> getCasesByContact(Id contactId) {
        return [
            SELECT Id,
            CaseNumber,
            Primary_Intent_A__c,
            Primary_Intent_B__c,
            Primary_Intent_C__c,
            Intent__c,
            Status,
            CreatedDate,
            Owner.Name,
            Description
            FROM Case
            WHERE ContactId = :contactId
            ORDER BY CreatedDate DESC
        ];
    }
    
    @AuraEnabled(cacheable=true)
  public static List<Case> getCasesForRecentMessagingSession(Id sessionId) {
    return [
      SELECT Id, CaseNumber, Status, CreatedDate
      FROM Case
      WHERE Messaging_Session__c = :sessionId
      ORDER BY CreatedDate DESC
    ];
  }

  @AuraEnabled
  public static Case createCaseFromSession(
      Id    sessionId,
      String description,
      String tier,
      String status,
      String primaryA,
      String primaryB,
      String primaryC,
      String secondaryA,
      String secondaryB,
      String secondaryC,
      String flags
  ) {
    // lookup the session to get the end-user Contact
    MessagingSession ms = [
      SELECT EndUserContactId
      FROM MessagingSession
      WHERE Id = :sessionId
      LIMIT 1
    ];
    Contact c = [
      SELECT AccountId
      FROM Contact
      WHERE Id = :ms.EndUserContactId
      LIMIT 1
    ];

    RecordType recordtype = [SELECT Id, Name, DeveloperName, SobjectType FROM RecordType where SobjectType = 'Case' and DeveloperName = 'Member_Case'];//Added by Manoj on 07/09
    
    Case cs = new Case(
      ContactId               = ms.EndUserContactId,
      AccountId               = c.AccountId,
      Description             = description,
      Tier__c                 = tier,
      // Changed status mapping field from status variable -> checked status nul then 'New'.
      Status                  = String.isBlank(status) ? 'New' : status,
      Primary_Intent_A__c     = primaryA,
      Primary_Intent_B__c     = primaryB,
      Primary_Intent_C__c     = primaryC,
      Secondary_Intent_A__c   = secondaryA,
      Secondary_Intent_B__c   = secondaryB,
      Secondary_Intent_C__c   = secondaryC,
      Messaging_Session__c     = sessionId,
      Flags__c                = flags,
      Origin                  = 'Chat',
      RecordtypeId = recordtype.Id //Added by Manoj on 07/09

    );
    insert cs;
    return cs;
  }
    @AuraEnabled(cacheable=true)
    public static List<NoteWrapper> getInteractions(Id contactId) {
        // 1) pull voice calls
        List<VoiceCall> calls = [
            SELECT Id, Name,Description,
            Intent__c, CallResolution, CallEndDateTime, Owner.Name,Primary_Intent_A__c,Primary_Intent_B__c,Primary_Intent_C__c
            FROM VoiceCall
            WHERE RelatedRecordId = :contactId
        ];

        /*
        * Added This on July 9 2025 for upgrading this TicketDashboard for Messaging Session
        * Queried Messaging Session matching 
        */
        List<MessagingSession> messagingSessionList = [
            SELECT Id, Name, ChannelName, ChannelGroup, ChannelIntent, EndTime, Owner.Name , EndUserContactId , CSR_Notes__c , Note_Status__c,Primary_Intent_A__c,Primary_Intent_B__c,Primary_Intent_C__c
            FROM MessagingSession WHERE EndUserContactId = :contactId
        ];


        // 3) wrap them
        List<NoteWrapper> notes = new List<NoteWrapper>();
        for (VoiceCall vc : calls) {
            notes.add(new NoteWrapper(vc));
        }
        

        /*
        * Added This on July 9 2025 for upgrading this TicketDashboard for Messaging Session
        */
        for(MessagingSession messagingSession : messagingSessionList){
            notes.add(new NoteWrapper(messagingSession));
        }
        
        // 4) sort descending by timestamp
        notes.sort();  // relies on NoteWrapper.compareTo
        
        return notes;
    }
    
    // ─── WRAPPER + Comparator ──────────────────────────────────────────────
    public class NoteWrapper implements Comparable {
        @AuraEnabled public String id;
        @AuraEnabled public String idLabel;
        @AuraEnabled public String recordUrl;
        @AuraEnabled public String channel;
        @AuraEnabled public String notes;
        @AuraEnabled public String intent;
        @AuraEnabled public String noteStatus;
        @AuraEnabled public String callEndTime;
        @AuraEnabled public String csrName;
        
        // internal field for sorting
        private Datetime sortKey;
        
        // ctor for VoiceCall
        public NoteWrapper(VoiceCall vc) {
            this.id          = vc.Id;
            this.idLabel     = vc.Name;
            this.recordUrl   = '/lightning/r/VoiceCall/' + vc.Id + '/view';
            this.channel     = 'Phone';
            this.notes       = vc.Description;
            // build a list of only the non-null intents
            List<String> parts = new List<String>();
            if (vc.Primary_Intent_A__c != null && vc.Primary_Intent_A__c != '') {
                parts.add(vc.Primary_Intent_A__c);
            }
            if (vc.Primary_Intent_B__c != null && vc.Primary_Intent_B__c != '') {
                parts.add(vc.Primary_Intent_B__c);
            }
            if (vc.Primary_Intent_C__c != null && vc.Primary_Intent_C__c != '') {
                parts.add(vc.Primary_Intent_C__c);
            }
            // join with semicolons, or use ' ' if you prefer
            this.intent = String.join(parts, ' > ');
                    this.noteStatus  = vc.CallResolution;
                    this.callEndTime = vc.CallEndDateTime != null
                        ? vc.CallEndDateTime.format('M/d/yyyy, h:mm a')
                        : '';
                    this.sortKey     = vc.CallEndDateTime;
                    this.csrName     = vc.Owner.Name;
        }
        
        /*
        * Created This constructor on July 9 2025 for upgrading this TicketDashboard for Messaging Session
        * Mapped 
        */
        public NoteWrapper(MessagingSession messagingSession){
            this.id          = messagingSession.Id;
            this.idLabel     = messagingSession.Name;
            this.recordUrl   = '/lightning/r/MessagingSession/' + messagingSession.Id + '/view';
            this.channel     = 'Chat';
            this.notes       = messagingSession.CSR_Notes__c;
            List<String> parts = new List<String>();
if (messagingSession.Primary_Intent_A__c != null && messagingSession.Primary_Intent_A__c != '') {
    parts.add(messagingSession.Primary_Intent_A__c);
}
if (messagingSession.Primary_Intent_B__c != null && messagingSession.Primary_Intent_B__c != '') {
    parts.add(messagingSession.Primary_Intent_B__c);
}
if (messagingSession.Primary_Intent_C__c != null && messagingSession.Primary_Intent_C__c != '') {
    parts.add(messagingSession.Primary_Intent_C__c);
}
// (repeat for secondaries if you want to show those here too)
this.intent = String.join(parts, ' > ');

        
           
            this.noteStatus  = messagingSession.Note_Status__c;
            List<EngagementAttendee> eaList = [
        SELECT InternalAttendee.Name, StartDateTime
        FROM EngagementAttendee
        WHERE EngagementId = :messagingSession.Id
        ORDER BY StartDateTime 
        LIMIT 1
    ];

    if (!eaList.isEmpty()) {
        EngagementAttendee ea = eaList[0];
        this.csrName     = (ea.InternalAttendee != null) ? ea.InternalAttendee.Name : '';
        this.callEndTime = (ea.StartDateTime != null)
                         ? ea.StartDateTime.format('M/d/yyyy, h:mm a')
                         : '';
        this.sortKey     = ea.StartDateTime;
    } else {
        // Fallback to session owner & end time
        this.csrName     = messagingSession.Owner.Name;
        this.callEndTime = (messagingSession.EndTime != null)
                         ? messagingSession.EndTime.format('M/d/yyyy, h:mm a')
                         : '';
        this.sortKey     = messagingSession.EndTime;
    }
        }

        // Comparable interface — sort descending
        public Integer compareTo(Object other) {
            NoteWrapper o = (NoteWrapper) other;
            // null‐safe
            if (this.sortKey == o.sortKey) return 0;
            // newer first
            return (this.sortKey > o.sortKey) ? -1 : 1;
        }

        
    }
    
    @AuraEnabled(cacheable=true)
public static List<Case> getCasesForRecentVoiceCall(Id callId) {
  return [
    SELECT Id, CaseNumber, Status, CreatedDate
    FROM Case
    WHERE Voice_Call__c = :callId
    ORDER BY CreatedDate DESC
  ];
}
    
    @AuraEnabled
public static Case createCase(
    Id contactId,
    Id voiceCallId,          // NEW parameter
    String description,
    String tier,
    String status,
    String primaryA,
    String primaryB,
    String primaryC,
    String secondaryA,
    String secondaryB,
    String secondaryC,
    String flags
) {
    Contact c = [SELECT AccountId FROM Contact WHERE Id = :contactId LIMIT 1];
    
      //Added by Manoj on 07/09
      RecordType recordtype = [SELECT Id, Name, DeveloperName, SobjectType FROM RecordType where SobjectType = 'Case' and DeveloperName = 'Member_Case'];

    
    Case cs = new Case(
      ContactId            = contactId,
      AccountId            = c.AccountId,
      Voice_Call__c        = voiceCallId,         // use the passed-in call
      Description          = description,
      Tier__c              = tier,
      // Changed status mapping field from status variable -> checked status nul then 'New'.
      Status                  = String.isBlank(status) ? 'New' : status,
      Primary_Intent_A__c  = primaryA,
      Primary_Intent_B__c  = primaryB,
      Primary_Intent_C__c  = primaryC,
      Secondary_Intent_A__c= secondaryA,
      Secondary_Intent_B__c= secondaryB,
      Secondary_Intent_C__c= secondaryC,
      Flags__c             = flags,
      Origin               = 'Phone',
      RecordtypeId = recordtype.Id //Added by Manoj on 07/09

    );
    insert cs;
    return cs;
}    
    
    
    
    
    // ─── BASIC DASHBOARD ────────────────────────────────────────────
    
    @AuraEnabled(cacheable=true)
    public static TicketDashboardWrapper getTicketDashboardData(Id contactId) {
        Contact c = [
            SELECT AccountId, FirstName, LastName, Account.Name, Email, Phone,Enroll__c,
            Preferred_Name__c, Preferred_Email__c,
            Preferred_Phone__c, Preferred_Language__c,Plan_Type__c,MailingStreet, MailingCity, MailingState, MailingPostalCode, MailingCountry
            FROM Contact
            WHERE Id = :contactId
            LIMIT 1
        ];
        TicketDashboardWrapper data = new TicketDashboardWrapper();
        data.memberName        = c.FirstName + ' ' + c.LastName;
        data.healthPlan        = c.Account.Name;
        data.phone             = c.Phone;
        data.email             = c.Email;
        data.preferredname     = c.Preferred_Name__c;
        data.preferredemail    = c.Preferred_Email__c;
        data.preferredphone    = c.Preferred_Phone__c;
        data.preferredlanguage = c.Preferred_Language__c;
        data.enrollment        = c.Enroll__c;
        data.plantype          = c.Plan_Type__c;
        data.address           = formatMailingAddress(c);
        
        // 1) Load your “link” defs from CMDT
        List<Knowledge_Link__mdt> linkDefs = [
            SELECT Article_Title__c, Link_Label__c
            FROM Knowledge_Link__mdt
            ORDER BY Sort_Order__c
        ];
        
        // 2) Build a Set of Titles for the IN clause
        Set<String> titles = new Set<String>();
        for (Knowledge_Link__mdt md : linkDefs) {
            titles.add(md.Article_Title__c);
        }
        
        // 3) Query only those Knowledge__kav records
        List<Knowledge__kav> kavs = [
            SELECT Id, Title
            FROM Knowledge__kav
            WHERE Title IN :titles
        ];
        
        // 4) Index them by Title
        Map<String, Knowledge__kav> kavByTitle = new Map<String, Knowledge__kav>();
        for (Knowledge__kav k : kavs) kavByTitle.put(k.Title, k);
        
        // 5) Build your wrapper in metadata order
        data.knowledgeArticles = new List<ArticleLink>();
        for (Knowledge_Link__mdt md : linkDefs) {
            Knowledge__kav k = kavByTitle.get(md.Article_Title__c);
            if (k != null) {
                data.knowledgeArticles.add(
                    new ArticleLink(
                        md.Link_Label__c,
                        '/lightning/r/Knowledge__kav/' + k.Id + '/view'
                    )
                );
            }
        }
        

        //Knowledge articles based on their account 
        List<String> accounttitles = new List<String>{
            
        };
            List<Knowledge__kav> accountkavs = [
                SELECT Id, Title
                FROM Knowledge__kav
                WHERE Title IN :accounttitles AND PublishStatus = 'Online'
            ];
        data.accountKnowledgeArticles = new List<ArticleLink>();
        for (Knowledge__kav k : accountkavs) {
            data.accountKnowledgeArticles.add(
                new ArticleLink(k.Title,'/lightning/r/Knowledge__kav/'+k.Id+'/view')
            );
        }
        
        data.accountId = c.AccountId;
        return data;
    }
    private static String formatMailingAddress(Contact c) {
    List<String> parts = new List<String>();

    if (!String.isBlank(c.MailingStreet))      parts.add(c.MailingStreet);
    if (!String.isBlank(c.MailingCity))        parts.add(c.MailingCity);

    // State + Postal together if present
    String statePostal = '';
    if (!String.isBlank(c.MailingState))       statePostal = c.MailingState;
    if (!String.isBlank(c.MailingPostalCode))  statePostal += (statePostal == '' ? '' : ' ') + c.MailingPostalCode;
    if (!String.isBlank(statePostal))          parts.add(statePostal);

    if (!String.isBlank(c.MailingCountry))     parts.add(c.MailingCountry);

    return String.join(parts, ', ');
}
    
    private static String getJwtToken() {
        
        return JWTTokenHelper.getJWT();
    }
    
    // ─── INTEGRATION DASHBOARD ────────────────────────────────────────
    
    
    private static void logCallout(String calloutType, Contact contact, Integer statusCode) {
        //to log the callouts
    }

    
    @AuraEnabled(cacheable=true)
    public static TicketDashboardIntegrationWrapper getTicketIntegrationDashboardData(Id contactId) {
        Contact c = [
            SELECT AccountId,ConsumerCode__c,TenantCode__c FROM Contact WHERE Id = :contactId LIMIT 1
        ];
        
        String jwtToken = getJwtToken();
        
        // 1) Fetch each status separately
        ConsumerTasksResponse availableRes;
        ConsumerTasksResponse inProgRes;
        ConsumerTasksResponse completedRes;
        try { availableRes = invokeConsumerTasks(c,'AVAILABLE', jwtToken); }
        catch(Exception e) { availableRes = new ConsumerTasksResponse(); availableRes.taskCollections = new List<ConsumerTasksResponse.TaskCollection>(); }
        try { inProgRes   = invokeConsumerTasks(c,'IN_PROGRESS', jwtToken); }
        catch(Exception e) { inProgRes   = new ConsumerTasksResponse(); inProgRes.taskCollections   = new List<ConsumerTasksResponse.TaskCollection>(); }
        try { completedRes= invokeConsumerTasks(c,'COMPLETED', jwtToken); }
        catch(Exception e) { completedRes= new ConsumerTasksResponse(); completedRes.taskCollections= new List<ConsumerTasksResponse.TaskCollection>(); }
        
        // 2) Reward rows
        TicketDashboardIntegrationWrapper integ = new TicketDashboardIntegrationWrapper();
        integ.rewardsTable = new List<RewardRow>();
        // helper to merge any response
        for (ConsumerTasksResponse ctr : new List<ConsumerTasksResponse>{availableRes,inProgRes,completedRes}) {
            if (ctr.taskCollections != null) {
                for (ConsumerTasksResponse.TaskCollection tc : ctr.taskCollections) {
                    if (tc.taskRewards != null) {
                        for (ConsumerTasksResponse.TaskRewardWrapper trw : tc.taskRewards) {
                            String status = trw.consumerTaskDto!=null
                                ? trw.consumerTaskDto.taskStatus
                                : 'AVAILABLE';
                            String rawDesc = trw.taskDetail.taskDescription;
    						String oneLineDesc = extractPlainText(rawDesc);
                            integ.rewardsTable.add(new RewardRow(
                                String.valueOf(trw.task.taskId),
                                trw.taskDetail.taskHeader,
                                oneLineDesc,
                                trw.taskReward.expiry.substring(0,10),
                                trw.taskReward.rewardDetails.rewardAmount,
                                status
                            ));
                        }
                    }
                }
            }
            if (ctr.otherTaskRewards != null) {
                for (ConsumerTasksResponse.TaskRewardWrapper trw : ctr.otherTaskRewards) {
                    // exactly the same mapping you do in the inner tc.taskRewards loop
                    String rawDesc = trw.taskDetail.taskDescription;
    				String oneLineDesc = extractPlainText(rawDesc);
                    integ.rewardsTable.add(new RewardRow(
                        String.valueOf(trw.task.taskId),
                        trw.taskDetail.taskHeader,
                        oneLineDesc,
                        trw.taskReward.expiry.substring(0,10),
                        trw.taskReward.rewardDetails.rewardAmount,
                        trw.consumerTaskDto != null
                        ? trw.consumerTaskDto.taskStatus
                        : 'AVAILABLE'
                    ));
                }
            }
        }
        
        
        
        // 3) Wallet totals & recent
        RewardWalletResponse walletRes;
        try {
            walletRes = invokeRewardWallet(c,jwtToken);
        } catch (Exception e) {
            walletRes = new RewardWalletResponse();
        }
        integ.maxAvailable     = walletRes.maxAvailable;
        integ.leftToEarn       = walletRes.leftToEarn;
        integ.availableToSpend = walletRes.availableToSpend;
        integ.recentRewards    = new List<RecentRewardActivityRow>();
        if (walletRes.recentTransactions != null) {
            for (RewardWalletResponse.Transaction1 rw : walletRes.recentTransactions) {
                String amt = (rw.transactionType=='S' ? '-' : '') + '$' + rw.transactionAmount;
                integ.recentRewards.add(new RecentRewardActivityRow(
                    rw.transactionCode,
                    rw.transactionDate.substring(0,10),
                    rw.transactionDetailType,
                    rw.description != null ? rw.description : rw.walletTypeName,
                    amt
                ));
            }
        }
        
        // 4) Purse balances
        CardTransactionsResponse cardsRes;
        try {
            cardsRes = invokeCardTransactions(c,jwtToken);
        } catch (Exception e) {
            cardsRes = new CardTransactionsResponse();
        }
        
        integ.purseBalance = new List<PurseBalanceRow>();
        if (cardsRes.cardWalletTransactions != null) {
            for (CardTransactionsResponse.CardWallet cw : cardsRes.cardWalletTransactions) {
                String expiry = cw.wallet.activeEndTs != null
                    ? cw.wallet.activeEndTs.substring(0,10)
                    : '';
                integ.purseBalance.add(new PurseBalanceRow(
                    cw.wallet.walletName,
                    '$'+cw.wallet.balance,
                    expiry
                ));
            }
        }
        
        // 5) Card transactions
        integ.cardTransactions = new List<CardTransactionRow>();
        if (cardsRes.cardWalletTransactions != null) {
            for (CardTransactionsResponse.CardWallet cw : cardsRes.cardWalletTransactions) {
                if (cw.recentTransactions != null) {
                    for (CardTransactionsResponse.Transaction1 txn : cw.recentTransactions) {
                        integ.cardTransactions.add(new CardTransactionRow(
                            txn.transactionCode,
                            txn.transactionDate.substring(0,10),
                            txn.transactionDetailType,
                            cw.wallet.walletName,
                            '$'+txn.transactionAmount,
                            txn.isPending ? 'Pending' : 'Completed',
                            txn.notes==null?'':txn.notes
                        ));
                    }
                }
            }
        }
        System.debug('rewardsTable===>'+integ.rewardsTable);
        System.debug('recentRewards===>'+integ.recentRewards);
        System.debug('purseBalance===>'+integ.purseBalance);
        System.debug('cardTransactions===>'+integ.cardTransactions);
        
        return integ;
    }
    public static String extractPlainText(String rawJson) {
        if (String.isBlank(rawJson)) return rawJson;
        String trimmed = rawJson.trim();
        if (trimmed.startsWith('[')) {
            try {
                // deserializeUntyped gives us List<Object> / Map<String,Object>
                List<Object> nodes = (List<Object>) JSON.deserializeUntyped(trimmed);
                for (Object n : nodes) {
                    Map<String,Object> node = (Map<String,Object>) n;
                    if (node.containsKey('data')) {
                        Map<String,Object> data = (Map<String,Object>) node.get('data');
                        if (data.containsKey('text')) {
                            return (String) data.get('text');
                        }
                    }
                }
            } catch (Exception e) {
                // not valid JSON, fall through
            }
        }
        // not JSON or didn't find a data.text node
        return rawJson;
    }
    
    
    private static ConsumerTasksResponse invokeConsumerTasks(Contact c, String status, String jwt) {
        HttpRequest req = new HttpRequest();
        req.setEndpoint(BASE_URL + '/task/consumer-tasks-by-task-status');
        req.setMethod('POST');
        req.setHeader('Authorization', 'Bearer ' + jwt);
        req.setHeader('Content-Type','application/json');
        req.setBody(JSON.serialize(new Map<String,Object>{
            'consumerCode' => c.ConsumerCode__c,
                'tenantCode'   => c.TenantCode__c,
                'taskStatus'   => status,
                'languageCode' => 'en-US'
                }));
        HttpResponse res = new Http().send(req);
        logCallout('task by task '+status, c, res.getStatusCode());
        System.debug('TaskbyTask response===>'+res);
        System.debug('TaskbyTask status: ' + res.getStatusCode());
        System.debug('TaskbyTask body: '   + res.getBody());
        if (res.getStatusCode() != 200) {
            throw new CalloutException('Tasks API ('+status+') failed: '+res.getStatus());
        }
        return (ConsumerTasksResponse) JSON.deserialize(res.getBody(), ConsumerTasksResponse.class);
    }
    
    private static RewardWalletResponse invokeRewardWallet(Contact c, String jwt) {
        HttpRequest req = new HttpRequest();
        req.setEndpoint(BASE_URL + '/rewards-wallets-transactions');
        req.setMethod('POST');
        req.setHeader('Authorization', 'Bearer ' + jwt);
        req.setHeader('Content-Type','application/json');
        req.setBody(JSON.serialize(new Map<String,Object>{'consumerCode'=>c.ConsumerCode__c,'count'=>0}));
        HttpResponse res = new Http().send(req);
        logCallout('Rewards wallet Data', c, res.getStatusCode());
        System.debug('Rewards response===>'+res);
        System.debug('Rewards status: ' + res.getStatusCode());
        System.debug('Rewards body: '   + res.getBody());
        if (res.getStatusCode()!=200) {
            throw new CalloutException('Wallet API failed: '+res.getStatus());
        }
        return (RewardWalletResponse) JSON.deserialize(res.getBody(), RewardWalletResponse.class);
    }
    
    private static CardTransactionsResponse invokeCardTransactions(Contact c, String jwt) {
        HttpRequest req = new HttpRequest();
        req.setEndpoint(BASE_URL + '/card-transactions');
        req.setMethod('POST');
        req.setHeader('Authorization', 'Bearer ' + jwt);
        req.setHeader('Content-Type','application/json');
        req.setBody(JSON.serialize(new Map<String,Object>{'consumerCode'=>c.ConsumerCode__c,'count'=>0}));
        HttpResponse res = new Http().send(req);
        logCallout('Card Transactions Data', c, res.getStatusCode());
        System.debug('response===>'+res);
        System.debug('CardTransactions status: ' + res.getStatusCode());
        System.debug('CardTransactions body: '   + res.getBody());
        if (res.getStatusCode()!=200) {
            throw new CalloutException('Card API failed: '+res.getStatus());
        }
        return (CardTransactionsResponse) JSON.deserialize(res.getBody(), CardTransactionsResponse.class);
    }
    
    
    // ─── WRAPPER CLASSES ─────────────────────────────────────────────────
    // 
    public class AdminLoginResponse {
        public String consumerCode;
        public String jwt;
        public List<ACL> acl;
        public String errorCode;
        public String errorMessage;
        public String errorDescription;
        public String errorDescriptionType;
    }
    public class ACL {
        public String tenantCode;
        public String role;
    }
    
    public class TicketDashboardWrapper {
        @AuraEnabled public String memberName, healthPlan, phone, email,enrollment,plantype,address;
        @AuraEnabled public String preferredname, preferredemail, preferredphone, preferredlanguage;
        @AuraEnabled public List<ArticleLink> knowledgeArticles;
        @AuraEnabled public List<ArticleLink> accountKnowledgeArticles;
        @AuraEnabled public Id accountId;
    }
    
    public class TicketDashboardIntegrationWrapper {
        @AuraEnabled public List<PurseBalanceRow>     purseBalance;
        @AuraEnabled public List<CardTransactionRow>  cardTransactions;
        @AuraEnabled public List<RewardRow>           rewardsTable;
        @AuraEnabled public List<RecentRewardActivityRow> recentRewards;
        @AuraEnabled public Integer maxAvailable, leftToEarn, availableToSpend;
    }
    
    public class RewardRow {
        @AuraEnabled public String  id, name, description, expirationDate;
        @AuraEnabled public Integer pointsAvailable;
        @AuraEnabled public String  status;
        public RewardRow(String i,String n,String d,String e,Integer p,String s){
            id=i; name=n; description=d; expirationDate=e; pointsAvailable=p; status=s;
        }
    }
    
    public class RecentRewardActivityRow {
        @AuraEnabled public String id, date1, status, description, amount;
        public RecentRewardActivityRow(String i,String dt,String st,String d,String a){
            id=i; date1=dt; status=st; description=d; amount=a;
        }
    }
    
    public class PurseBalanceRow {
        @AuraEnabled public String purse, balance, expirationDate;
        public PurseBalanceRow(String p,String b,String e){
            purse=p; balance=b; expirationDate=e;
        }
    }
    
    public class CardTransactionRow {
        @AuraEnabled public String id, date1, type, merchant, amount, status, notes;
        public CardTransactionRow(String i,String d,String t,String m,String a,String s,String n){
            id=i; date1=d; type=t; merchant=m; amount=a; status=s; notes=n;
        }
    }
    
    public class ArticleLink {
        @AuraEnabled public String title, url;
        public ArticleLink(String t,String u){ title=t; url=u; }
    }
    
    public class PlanRule {
        @AuraEnabled public String id, configured, description, mcc;
        public PlanRule(String i,String c,String d,String m){
            id=i; configured=c; description=d; mcc=m;
        }
    }
    
    @AuraEnabled
    public static Boolean performCardMaintenance(
        Id     contactId,
        String actionType,
        String reason,
        String memo
    ) {
        Contact c = [
            SELECT ConsumerCode__c, TenantCode__c, Birthdate
            FROM Contact
            WHERE Id = :contactId
            LIMIT 1
        ];
        String jwtToken = getJwtToken();
        String consumerCode = c.ConsumerCode__c;
        String tenantCode   = c.TenantCode__c;
        
        Map<String,Object> body;
        String endpoint;
        
        if (actionType == 'Activate') {
            endpoint = BASE_URL + '/consumer/verify-and-activate-card';
            if (c.Birthdate == null || reason == null || reason.length() != 4) {
                throw new IllegalArgumentException('DOB or last 4 digits not provided');
            }
            body = new Map<String,Object>{
                'consumerCode' => consumerCode,
                    'tenantCode'   => tenantCode,
                    'dob'          => DateTime.newInstance(c.Birthdate, Time.newInstance(0, 0, 0, 0)).format('yyyy-MM-dd'),
                    'cardLast4'    => reason
                    };
                        } else if (actionType == 'Freeze' || actionType == 'Unfreeze') {
                            endpoint = BASE_URL + '/fis/freeze-card-operation';
                            body = new Map<String,Object>{
                                'consumerCode'   => consumerCode,
                                    'tenantCode'     => tenantCode,
                                    'cardOperation'  => actionType
                                    };
                                        } else if (actionType == 'Replace') {
                                            endpoint = BASE_URL + '/fis/reissue-card';
                                            body = new Map<String,Object>{
                                                'consumerCode' => consumerCode,
                                                    'tenantCode'   => tenantCode
                                                    };
                                                        } else {
                                                            throw new IllegalArgumentException('Unknown card action: ' + actionType);
                                                        }
        
        HttpRequest req = new HttpRequest();
        req.setEndpoint(endpoint);
        req.setMethod('POST');
        req.setHeader('Authorization', 'Bearer ' + jwtToken);
        req.setHeader('Content-Type','application/json');
        req.setBody(JSON.serialize(body));
        
        Http http = new Http();
        HttpResponse res = http.send(req);
        logCallout('Card ' + actionType, c, res.getStatusCode());
        System.debug('CardMaintenance response: ' + res.getBody());
        
        if (res.getStatusCode() == 200) {
            Map<String, Object> result = (Map<String, Object>) JSON.deserializeUntyped(res.getBody());
            if (result.containsKey('success') && (Boolean)result.get('success') == true) {
                return true;
            }
        }
        throw new CalloutException(actionType + ' callout failed: ' + res.getBody());
    }
    
    @AuraEnabled
    public static String getCardStatus(Id contactId) {
        Contact c = [
            SELECT ConsumerCode__c, TenantCode__c
            FROM Contact
            WHERE Id = :contactId
            LIMIT 1
        ];
        String jwtToken = getJwtToken();
        
        Map<String, String> body = new Map<String, String>{
            'consumerCode' => c.ConsumerCode__c,
                'tenantCode'   => c.TenantCode__c
                };
                    
                    HttpRequest req = new HttpRequest();
        req.setEndpoint(BASE_URL + '/fis/card-status');
        req.setMethod('POST');
        req.setHeader('Authorization', 'Bearer ' + jwtToken);
        req.setHeader('Content-Type', 'application/json');
        req.setBody(JSON.serialize(body));
        
        HttpResponse res = new Http().send(req);
        logCallout('Card Status', c, res.getStatusCode());
        if (res.getStatusCode() == 200) {
            Map<String, Object> result = (Map<String, Object>) JSON.deserializeUntyped(res.getBody());
            return (String) result.get('cardStatus');
        } else {
            throw new CalloutException('Card Status check failed: ' + res.getBody());
        }
    }
    
    
}