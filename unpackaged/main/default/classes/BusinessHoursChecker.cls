// BusinessHoursChecker.cls
public with sharing class BusinessHoursChecker {
    @InvocableMethod(label='Check if Current Time is Within Default Business Hours' description='Returns true if now is within the Default Business Hours')
    public static List<BusinessHoursResult> isWithinDefaultBusinessHours(List<String> dummyInput) {
        // Query the Default Business Hours record
        BusinessHours bh = [SELECT Id FROM BusinessHours WHERE IsDefault=true LIMIT 1];
        System.debug('BusinessHours'+bh);
        Boolean isWithin = BusinessHours.isWithin(bh.Id, System.now());
		 System.debug('System.now()'+System.now());
        BusinessHoursResult result = new BusinessHoursResult();
        result.isWithin = isWithin;

        // Return as a list (InvocableMethod requires a list)
        return new List<BusinessHoursResult>{ result };
    }

    public class BusinessHoursResult {
        @InvocableVariable(label='Is Within Business Hours')
        public Boolean isWithin;
    }
}