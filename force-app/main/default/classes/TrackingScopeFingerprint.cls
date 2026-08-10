/** Trusted, complete-scope authority fingerprint. This deliberately bypasses caller sharing. */
public without sharing class TrackingScopeFingerprint {
    public static final String VERSION = 'v1:';

    public static String forImplementation(Id implementationId) {
        if (implementationId == null) return null;
        return forImplementations(new Set<Id>{implementationId}).get(implementationId);
    }
    /** Uses exactly two trusted complete-scope queries regardless of implementation count. */
    public static Map<Id, String> forImplementations(Set<Id> implementationIds) {
        assertScopeReadable();
        return calculate(implementationIds);
    }
    /**
     * Computes scope only for a previously authorized root consumed by a trusted read-only
     * authority assessment. This is not a general user-facing scope-read API.
     */
    public static Map<Id, String> forTrustedAuthorityAssessment(Set<Id> implementationIds) {
        return calculate(implementationIds);
    }
    private static Map<Id, String> calculate(Set<Id> implementationIds) {
        Map<Id, List<String>> rowsByImplementation = new Map<Id, List<String>>();
        Map<Id, String> results = new Map<Id, String>();
        if (implementationIds == null || implementationIds.isEmpty()) return results;
        for (Id implementationId : implementationIds) rowsByImplementation.put(implementationId, new List<String>());
        for (Asset asset : [SELECT Id, Implementation__c, Platform__c, TrackingOps_Key__c, Telemetry_Key__c FROM Asset WHERE Implementation__c IN :implementationIds WITH SYSTEM_MODE]) {
            rowsByImplementation.get(asset.Implementation__c).add('A' + fields(new List<Object>{asset.Id, asset.Implementation__c, asset.Platform__c, asset.TrackingOps_Key__c, asset.Telemetry_Key__c}));
        }
        for (Tracking_Requirement__c requirement : [SELECT Id, Implementation__c, Asset__c, Event_Name__c, Property_Name__c, Expected_Data_Type__c, Required__c, Platform__c, Journey__c, Business_Importance__c, Review_Status__c FROM Tracking_Requirement__c WHERE Implementation__c IN :implementationIds AND Review_Status__c = 'Approved' WITH SYSTEM_MODE]) {
            rowsByImplementation.get(requirement.Implementation__c).add('R' + fields(new List<Object>{requirement.Id, requirement.Implementation__c, requirement.Asset__c, requirement.Event_Name__c, requirement.Property_Name__c, requirement.Expected_Data_Type__c, requirement.Required__c, requirement.Platform__c, requirement.Journey__c, requirement.Business_Importance__c, requirement.Review_Status__c}));
        }
        for (Id implementationId : implementationIds) {
            List<String> rows = rowsByImplementation.get(implementationId);
            rows.sort();
            results.put(implementationId, VERSION + EncodingUtil.convertToHex(Crypto.generateDigest('SHA-256', Blob.valueOf(fields(new List<Object>{implementationId, String.join(rows, '')})))));
        }
        return results;
    }

    public static Boolean matchesCurrent(Id implementationId, String fingerprint) {
        return isWellFormed(fingerprint) && fingerprint == forImplementation(implementationId);
    }
    public static Boolean isWellFormed(String fingerprint) {
        return !String.isBlank(fingerprint) && Pattern.matches('^v1:[0-9a-f]{64}$', fingerprint);
    }
    private static String fields(List<Object> values) {
        String result = '';
        for (Object value : values) {
            if (value == null) result += '-1:';
            else { String text = String.valueOf(value); result += String.valueOf(text.length()) + ':' + text; }
        }
        return result;
    }
    private static void assertScopeReadable() {
        if (!Schema.sObjectType.Asset.isAccessible() || !Schema.sObjectType.Tracking_Requirement__c.isAccessible()
            || !Schema.sObjectType.Asset.fields.Implementation__c.isAccessible()
            || !Schema.sObjectType.Asset.fields.Platform__c.isAccessible()
            || !Schema.sObjectType.Tracking_Requirement__c.fields.Implementation__c.isAccessible()
            || !Schema.sObjectType.Tracking_Requirement__c.fields.Review_Status__c.isAccessible()) {
            throw new SecurityException('ACCESS_DENIED: Validation scope cannot be read.');
        }
    }
}
