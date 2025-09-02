global class JWTJITUpdater implements Auth.SamlJitHandler {
    
    global User createUser(
        Id samlSsoProviderId,
        Id communityId,
        Id portalId,
        String federationIdentifier,
        Map<String, String> attributes,
        String samlSubject
    ) {
        // You don’t want to create new users
        throw new System.UnsupportedOperationException('JIT user creation not supported.');

    }

    global void updateUser(
        Id userId,
        Id samlSsoProviderId,
        Id communityId,
        Id portalId,
        String federationIdentifier,
        Map<String, String> attributes,
        String samlSubject
    ) { System.debug('entered jitupdater'+userId);
       
        User u = [SELECT Id, JWT_Token__c FROM User WHERE Id = :userId LIMIT 1];
       System.debug('entered jitupdater'+attributes.get('InternalJWT'));
        u.JWT_Token__c = attributes.get('InternalJWT');
        update u;
    }
}