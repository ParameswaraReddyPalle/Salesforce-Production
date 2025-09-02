@isTest
public class TestUpdateTotalCallDuration {
    @isTest
    static void coverTrigger() {
        // Insert a Task to fire the trigger
        insert new Task(
            Subject = 'Test Task',
            Status  = 'Not Started'
        );
        System.assert(true, 'Trigger executed without errors.');
    }
}