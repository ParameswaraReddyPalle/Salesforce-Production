@isTest
public class BotFAQServiceTest {
@isTest
    static void testGetReply() {
        // Prepare input
        BotFAQService.BotRequest request = new BotFAQService.BotRequest();
        request.userInput = 'Didn\'t Receive My Reward';

        List<BotFAQService.BotRequest> requests = new List<BotFAQService.BotRequest>{ request };

        // Call the invocable method
        List<BotFAQService.BotResponse> responses = BotFAQService.getReply(requests);

        // Validate response
        System.assertEquals(1, responses.size());
        System.debug(responses);
       // System.assertEquals('Echo: Hello, Einstein Bot', responses[0].reply);
    }

}