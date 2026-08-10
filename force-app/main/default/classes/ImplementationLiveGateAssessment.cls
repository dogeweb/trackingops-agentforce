/**
 * Read-only, system-context assessment shared by the hard Live trigger and Agentforce readiness.
 * The system context is intentional: authority checks must not become weaker when rows are hidden.
 */
public without sharing class ImplementationLiveGateAssessment {
    public class Result {
        public Boolean eligible = false;
        public Boolean currentScopeAuthoritative = false;
        public List<String> reasonCodes = new List<String>();
        public List<String> blockers = new List<String>();
    }

    public static Map<Id, Result> assess(Set<Id> implementationIds) {
        return assessInternal(implementationIds, false);
    }
    /**
     * Read-only authority assessment for roots already resolved in USER_MODE by the facade.
     * It deliberately does not grant the caller child-object CRUD/FLS or return child records.
     */
    public static Map<Id, Result> assessAuthorizedReadRoots(Set<Id> implementationIds) {
        return assessInternal(implementationIds, true);
    }
    private static Map<Id, Result> assessInternal(Set<Id> implementationIds, Boolean trustedReadRoots) {
        Map<Id, Result> results = new Map<Id, Result>();
        if (implementationIds == null || implementationIds.isEmpty()) return results;
        for (Id implementationId : implementationIds) results.put(implementationId, new Result());

        TrackingOps_Config__mdt config = TrackingOps_Config__mdt.getInstance('Default');
        Map<Id, Implementation__c> storedById = new Map<Id, Implementation__c>([ // NOPMD - integrity assessment must read committed authority.
            SELECT Id, Source_Opportunity_Key__c, Customer_Signoff__c, Tracking_Plan_Reviewed__c
            FROM Implementation__c WHERE Id IN :implementationIds WITH SYSTEM_MODE
        ]);
        Map<Id, Validation_Run__c> latestRuns = latestCrossAssetRuns(implementationIds);
        Map<Id, String> currentFingerprints = trustedReadRoots
            ? TrackingScopeFingerprint.forTrustedAuthorityAssessment(implementationIds)
            : TrackingScopeFingerprint.forImplementations(implementationIds);
        Set<Id> blockedImplementations = openBlockedImplementations(implementationIds);
        Map<Id, Set<String>> onboardingKeys = new Map<Id, Set<String>>();
        Map<Id, Set<String>> completedOnboardingKeys = new Map<Id, Set<String>>();
        for (Task taskRecord : [ // NOPMD - task sharing/FLS cannot weaken a go-live assessment.
            SELECT Implementation__c, Status, TrackingOps_Task_Key__c FROM Task
            WHERE Implementation__c IN :implementationIds AND TrackingOps_Task_Key__c != NULL WITH SYSTEM_MODE
        ]) {
            if (!taskRecord.TrackingOps_Task_Key__c.contains(':onboarding:')) continue;
            add(onboardingKeys, taskRecord.Implementation__c, taskRecord.TrackingOps_Task_Key__c);
            if (taskRecord.Status == 'Completed') add(completedOnboardingKeys, taskRecord.Implementation__c, taskRecord.TrackingOps_Task_Key__c);
        }

        for (Id implementationId : implementationIds) {
            Result result = results.get(implementationId);
            Implementation__c stored = storedById.get(implementationId);
            Validation_Run__c run = latestRuns.get(implementationId);
            if (config == null) block(result, 'CONFIGURATION_UNAVAILABLE', 'TrackingOps configuration is unavailable');
            if (run == null) block(result, 'AUTHORITATIVE_RUN_MISSING', 'no authoritative cross-asset validation run exists');
            else {
                result.currentScopeAuthoritative = TrackingScopeFingerprint.isWellFormed(run.Scope_Fingerprint__c)
                    && run.Scope_Fingerprint__c == currentFingerprints.get(implementationId);
                if (!result.currentScopeAuthoritative) block(result, 'SCOPE_REVALIDATION_REQUIRED', 'validated tracking scope changed; revalidation is required');
                if (run.Overall_Status__c != 'Pass') block(result, 'LATEST_VALIDATION_NOT_PASS', 'latest authoritative validation is not Pass');
                if (run.Telemetry_Source__c != 'Core Fallback' && run.Telemetry_Source__c != 'Data 360') block(result, 'SOURCE_NOT_AUTHORIZED', 'latest validation source is not authorized for go-live');
                if (run.Coverage_Percent__c == null || config == null || run.Coverage_Percent__c < config.Readiness_Threshold__c) block(result, 'READINESS_BELOW_THRESHOLD', 'authoritative coverage is below the readiness threshold');
                ValidationEvidenceTimePolicy.Assessment timeAssessment = ValidationEvidenceTimePolicy.assess(run.Window_Start__c, run.Window_End__c, run.Evidence_At__c);
                if (!timeAssessment.valid) block(result, timeAssessment.code, 'authoritative telemetry evidence is invalid: ' + timeAssessment.code);
            }
            if (blockedImplementations.contains(implementationId)) block(result, 'OPEN_BLOCKING_FINDINGS', 'open Critical or High validation findings remain');
            if (stored == null || !stored.Customer_Signoff__c) block(result, 'CUSTOMER_SIGNOFF_REQUIRED', 'customer signoff is not recorded');
            if (stored == null || !stored.Tracking_Plan_Reviewed__c) block(result, 'TRACKING_PLAN_REVIEW_REQUIRED', 'tracking-plan review is not recorded');
            Set<String> required = canonicalOnboardingKeys(stored == null ? null : stored.Source_Opportunity_Key__c);
            Set<String> actual = onboardingKeys.get(implementationId);
            Set<String> completed = completedOnboardingKeys.get(implementationId);
            if (required == null) block(result, 'ONBOARDING_KEY_MALFORMED', 'canonical onboarding key source is malformed');
            else if (actual == null || !actual.equals(required)) block(result, 'ONBOARDING_TASKS_INVALID', 'canonical six onboarding Tasks are missing, malformed, or unexpected');
            else if (completed == null || !completed.equals(required)) block(result, 'ONBOARDING_TASKS_INCOMPLETE', 'canonical six onboarding Tasks are not all Completed');
            result.eligible = result.reasonCodes.isEmpty();
        }
        return results;
    }

    private static void block(Result result, String code, String message) { result.reasonCodes.add(code); result.blockers.add(message); }
    private static void add(Map<Id, Set<String>> values, Id implementationId, String value) {
        if (!values.containsKey(implementationId)) values.put(implementationId, new Set<String>());
        values.get(implementationId).add(value);
    }
    private static Map<Id, Validation_Run__c> latestCrossAssetRuns(Set<Id> implementationIds) {
        Map<Id, Validation_Run__c> results = new Map<Id, Validation_Run__c>();
        for (Validation_Run__c run : [ // NOPMD - authority read intentionally ignores caller visibility.
            SELECT Id, Implementation__c, Overall_Status__c, Coverage_Percent__c, Evidence_At__c,
                Window_Start__c, Window_End__c, Telemetry_Source__c, Scope_Fingerprint__c
            FROM Validation_Run__c WHERE Implementation__c IN :implementationIds AND Asset__c = NULL
            WITH SYSTEM_MODE ORDER BY Completed_At__c DESC NULLS LAST, CreatedDate DESC
        ]) if (!results.containsKey(run.Implementation__c)) results.put(run.Implementation__c, run);
        return results;
    }
    private static Set<Id> openBlockedImplementations(Set<Id> implementationIds) {
        Set<Id> results = new Set<Id>();
        for (Validation_Finding__c finding : [ // NOPMD - authority read intentionally ignores caller visibility.
            SELECT Implementation__c FROM Validation_Finding__c WHERE Implementation__c IN :implementationIds
            AND Status__c IN ('Open', 'Remediating') AND Severity__c IN ('Critical', 'High') WITH SYSTEM_MODE
        ]) results.add(finding.Implementation__c);
        return results;
    }
    private static Set<String> canonicalOnboardingKeys(String sourceOpportunityKey) {
        if (String.isBlank(sourceOpportunityKey) || !Pattern.matches('^[a-zA-Z0-9]{15}(?:[a-zA-Z0-9]{3})?$', sourceOpportunityKey)) return null;
        Set<String> keys = new Set<String>();
        for (String subject : new List<String>{'Sponsor Confirmation', 'Technical Discovery', 'Tracking Plan Import', 'Telemetry Connection', 'Validation', 'Go-Live Review'}) keys.add(sourceOpportunityKey + ':onboarding:' + subject);
        return keys;
    }
}
