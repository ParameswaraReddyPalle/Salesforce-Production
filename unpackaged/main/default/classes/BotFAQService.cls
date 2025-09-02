public with sharing class BotFAQService {
    
    public class BotRequest {
        @InvocableVariable(label='User Input' required=true)
        public String userInput;
    }
    
    public class BotResponse {
        @InvocableVariable(label='Bot Reply')
        public String reply;
    }

    @InvocableMethod(label='Get Bot Response KP')
    public static List<BotResponse> getReply(List<BotRequest> requests) {
        List<BotResponse> responses = new List<BotResponse>();
        for (BotRequest req : requests) {
            BotResponse res = new BotResponse();
            res.reply = '';
            String inputStr = req.userInput;
            String outputstr = inputStr.replaceAll('[^a-zA-Z0-9]', '');
            System.debug(outputstr);  // Output: HelloWorldHowareyou
            List<FAQ__mdt>  faqs = [SELECT DeveloperName, Message_1__c
                             FROM FAQ__mdt
                             WHERE DeveloperName =:outputstr AND Client__c = 'KP'
                             LIMIT 1];
            if(faqs.size() > 0)
            	res.reply = faqs[0].Message_1__c;
            responses.add(res);
        }
        system.debug( responses);
        return responses;
    }
    
    

}