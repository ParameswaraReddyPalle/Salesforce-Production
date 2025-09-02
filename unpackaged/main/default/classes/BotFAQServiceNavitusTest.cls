@isTest
public class BotFAQServiceNavitusTest {
@isTest
    static void testGetReply() {
        // Prepare input
        BotFAQServiceNavitus.BotRequest request = new BotFAQServiceNavitus.BotRequest();
        request.userInput = 'Prize Info';

        List<BotFAQServiceNavitus.BotRequest> requests = new List<BotFAQServiceNavitus.BotRequest>{ request };

        // Call the invocable method
        List<BotFAQServiceNavitus.BotResponse> responses = BotFAQServiceNavitus.getReplyNavitus(requests);

        // Validate response
        System.assertEquals(1, responses.size());
        System.debug(responses);
       // System.assertEquals('Echo: Hello, Einstein Bot', responses[0].reply);
    }

}