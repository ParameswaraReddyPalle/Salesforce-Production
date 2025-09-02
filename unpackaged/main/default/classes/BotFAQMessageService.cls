public class BotFAQMessageService {
    
    public class BotSecondRequest {
        @InvocableVariable(label='User Input' required=true)
        public String userInput;
    }
    
    public class BotSecondResponse {
        @InvocableVariable(label='Bot Reply')
        public String reply;
    }
    @InvocableMethod(label='Get 2nd Bot Response')
    public static List<BotSecondResponse> getReply(List<BotSecondRequest> requests) {
        List<BotSecondResponse> responses = new List<BotSecondResponse>();
        for (BotSecondRequest req : requests) {
            BotSecondResponse res = new BotSecondResponse();
            
            if (String.isBlank(req.userInput)) {
                res.reply = 'Please provide a valid input';
                responses.add(res);
                continue;
            }
            
            String inputStr = req.userInput;
            String outputstr = inputStr.replaceAll('[^a-zA-Z0-9]', '');
            System.debug(outputstr);
            res.reply = 'No FAQ found for your query';
            
            responses.add(res);
        }
        system.debug(responses);
        return responses;
    }
    
}