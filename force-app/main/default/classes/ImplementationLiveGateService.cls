/**
 * Integrity guard for the Live transition. This deliberately runs without sharing because a
 * before-trigger gate must inspect authoritative records even when the requesting user cannot
 * read every finding or Task; otherwise sharing/FLS could become a go-live bypass. It performs
 * no DML and only adds an error to the pending Implementation update.
 */
public without sharing class ImplementationLiveGateService {
    public static void enforce(List<Implementation__c> incoming, Map<Id, Implementation__c> priorById) {
        Set<Id> candidateIds = new Set<Id>();
        for (Implementation__c record : incoming) {
            if (record.Status__c == 'Live' && priorById.get(record.Id).Status__c != 'Live') candidateIds.add(record.Id);
        }
        if (candidateIds.isEmpty()) return;

        TrackingOps_Config__mdt config = TrackingOps_Config__mdt.getInstance('Default');
        Map<Id, Implementation__c> storedById = new Map<Id, Implementation__c>([ // NOPMD - integrity gate deliberately reads committed authority in trigger system context.
            SELECT Id, Source_Opportunity_Key__c, Customer_Signoff__c, Tracking_Plan_Reviewed__c FROM Implementation__c WHERE Id IN :candidateIds
        ]);
        Map<Id, Validation_Run__c> latestRuns = latestCrossAssetRuns(candidateIds);
        Map<Id, String> currentFingerprints = TrackingScopeFingerprint.forImplementations(candidateIds);
        Set<Id> blockedImplementations = openBlockedImplementations(candidateIds);
        Map<Id, Set<String>> onboardingKeysByImplementation = new Map<Id, Set<String>>();
        Map<Id, Set<String>> completedOnboardingKeysByImplementation = new Map<Id, Set<String>>();
        for (Task taskRecord : [ // NOPMD - integrity gate must not become bypassable through Task sharing/FLS.
            SELECT Implementation__c, Status, TrackingOps_Task_Key__c FROM Task
            WHERE Implementation__c IN :candidateIds AND TrackingOps_Task_Key__c != NULL
        ]) {
            if (!taskRecord.TrackingOps_Task_Key__c.contains(':onboarding:')) continue;
            if (!onboardingKeysByImplementation.containsKey(taskRecord.Implementation__c)) onboardingKeysByImplementation.put(taskRecord.Implementation__c, new Set<String>());
            onboardingKeysByImplementation.get(taskRecord.Implementation__c).add(taskRecord.TrackingOps_Task_Key__c);
            if (taskRecord.Status == 'Completed') {
                if (!completedOnboardingKeysByImplementation.containsKey(taskRecord.Implementation__c)) completedOnboardingKeysByImplementation.put(taskRecord.Implementation__c, new Set<String>());
                completedOnboardingKeysByImplementation.get(taskRecord.Implementation__c).add(taskRecord.TrackingOps_Task_Key__c);
            }
        }

        for (Implementation__c record : incoming) {
            if (!candidateIds.contains(record.Id)) continue;
            List<String> blockers = new List<String>();
            Implementation__c stored = storedById.get(record.Id);
            Validation_Run__c run = latestRuns.get(record.Id);
            if (config == null) blockers.add('TrackingOps configuration is unavailable');
            if (run == null) blockers.add('no authoritative cross-asset validation run exists');
            else {
                if (!TrackingScopeFingerprint.isWellFormed(run.Scope_Fingerprint__c) || run.Scope_Fingerprint__c != currentFingerprints.get(record.Id)) blockers.add('validated tracking scope changed; revalidation is required');
                if (run.Overall_Status__c != 'Pass') blockers.add('latest authoritative validation is not Pass');
                if (run.Telemetry_Source__c != 'Core Fallback' && run.Telemetry_Source__c != 'Data 360') blockers.add('latest validation source is not authorized for go-live');
                if (run.Coverage_Percent__c == null || config == null || run.Coverage_Percent__c < config.Readiness_Threshold__c) blockers.add('authoritative coverage is below the readiness threshold');
                ValidationEvidenceTimePolicy.Assessment timeAssessment = ValidationEvidenceTimePolicy.assess(run.Window_Start__c, run.Window_End__c, run.Evidence_At__c);
                if (!timeAssessment.valid) blockers.add('authoritative telemetry evidence is invalid: ' + timeAssessment.code);
            }
            if (blockedImplementations.contains(record.Id)) blockers.add('open Critical or High validation findings remain');
            // Read the committed record, not values supplied in this Status update.
            if (stored == null || !stored.Customer_Signoff__c) blockers.add('customer signoff is not recorded');
            if (stored == null || !stored.Tracking_Plan_Reviewed__c) blockers.add('tracking-plan review is not recorded');
            Set<String> requiredKeys = canonicalOnboardingKeys(stored == null ? null : stored.Source_Opportunity_Key__c);
            Set<String> actualKeys = onboardingKeysByImplementation.get(record.Id);
            Set<String> completedKeys = completedOnboardingKeysByImplementation.get(record.Id);
            if (requiredKeys == null) blockers.add('canonical onboarding key source is malformed');
            else if (actualKeys == null || !actualKeys.equals(requiredKeys)) blockers.add('canonical six onboarding Tasks are missing, malformed, or unexpected');
            else if (completedKeys == null || !completedKeys.equals(requiredKeys)) blockers.add('canonical six onboarding Tasks are not all Completed');
            if (!blockers.isEmpty()) record.Status__c.addError('Go-live is blocked by authoritative evidence: ' + String.join(blockers, '; ') + '.');
        }
    }

    private static Map<Id, Validation_Run__c> latestCrossAssetRuns(Set<Id> implementationIds) {
        Map<Id, Validation_Run__c> results = new Map<Id, Validation_Run__c>();
        for (Validation_Run__c run : [ // NOPMD - integrity gate reads authoritative validation evidence in system context.
            SELECT Id, Implementation__c, Overall_Status__c, Coverage_Percent__c, Evidence_At__c, Completed_At__c, Window_Start__c, Window_End__c, Telemetry_Source__c, Scope_Fingerprint__c
            FROM Validation_Run__c WHERE Implementation__c IN :implementationIds AND Asset__c = NULL
            ORDER BY Completed_At__c DESC NULLS LAST, CreatedDate DESC
        ]) if (!results.containsKey(run.Implementation__c)) results.put(run.Implementation__c, run);
        return results;
    }
    private static Set<Id> openBlockedImplementations(Set<Id> implementationIds) {
        Set<Id> results = new Set<Id>();
        for (Validation_Finding__c finding : [ // NOPMD - integrity gate reads open blockers regardless of caller visibility.
            SELECT Implementation__c FROM Validation_Finding__c WHERE Implementation__c IN :implementationIds
            AND Status__c IN ('Open', 'Remediating') AND Severity__c IN ('Critical', 'High')
        ]) results.add(finding.Implementation__c);
        return results;
    }
    private static Set<String> canonicalOnboardingKeys(String sourceOpportunityKey) {
        if (String.isBlank(sourceOpportunityKey) || !Pattern.matches('^[a-zA-Z0-9]{15}(?:[a-zA-Z0-9]{3})?$', sourceOpportunityKey)) return null;
        Set<String> keys = new Set<String>();
        for (String subject : new List<String>{'Sponsor Confirmation', 'Technical Discovery', 'Tracking Plan Import', 'Telemetry Connection', 'Validation', 'Go-Live Review'}) {
            keys.add(sourceOpportunityKey + ':onboarding:' + subject);
        }
        return keys;
    }
}
