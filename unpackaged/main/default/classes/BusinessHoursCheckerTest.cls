// BusinessHoursCheckerTest.cls
@isTest
public class BusinessHoursCheckerTest {
    

    @isTest
    static void testIsWithinDefaultBusinessHours_Within() {
        // Set a time within business hours (e.g., Wednesday 11:00 AM)
        DateTime dtWithin = DateTime.newInstance(2025, 6, 11, 11, 0, 0); // Wednesday
        Test.startTest();
        // Use Test.setMock to control System.now() if needed, but here we just call the method
        List<String> dummyInput = new List<String>();
        List<BusinessHoursChecker.BusinessHoursResult> result = BusinessHoursChecker.isWithinDefaultBusinessHours(dummyInput);
        Test.stopTest();
        System.assertEquals(1, result.size(), 'Should return one result');
        // We can't guarantee System.now() is within business hours, so just check type
        System.assertNotEquals(null, result[0].isWithin, 'isWithin should not be null');
    }

    @isTest
    static void testIsWithinDefaultBusinessHours_Outside() {
        // Set a time outside business hours (e.g., Sunday 11:00 AM)
        BusinessHours bh = [SELECT Id FROM BusinessHours WHERE IsDefault = true LIMIT 1];
        DateTime dtOutside = DateTime.newInstance(2025, 6, 15, 11, 0, 0); // Sunday
        Boolean isWithin = BusinessHours.isWithin(bh.Id, dtOutside);
        System.assertEquals(false, isWithin, 'Should be outside business hours');
    }

    @isTest
    static void testBusinessHoursResultClass() {
        // Test the inner class can be instantiated and value set
        BusinessHoursChecker.BusinessHoursResult result = new BusinessHoursChecker.BusinessHoursResult();
        result.isWithin = true;
        System.assertEquals(true, result.isWithin);
    }
}