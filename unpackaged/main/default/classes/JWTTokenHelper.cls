public with sharing class JWTTokenHelper {
    // Save JWT token to current user record
    public static void storeJWT(String jwt) {
        if (String.isBlank(jwt)) return;

        User currentUser = [SELECT Id, JWT_Token__c FROM User WHERE Id = :UserInfo.getUserId()];
        currentUser.JWT_Token__c = jwt;
        update currentUser;
    }

    public static String getJWT() {
        User currentUser = [SELECT Id, JWT_Token__c FROM User WHERE Id = :UserInfo.getUserId()];
    return currentUser.JWT_Token__c;
}


}