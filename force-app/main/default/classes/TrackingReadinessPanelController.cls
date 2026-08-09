/** Read-only record-page DTO. It reports stored deterministic evidence only. */
public inherited sharing class TrackingReadinessPanelController {
    public class FindingSummary {
        @AuraEnabled public Id id;
        @AuraEnabled public String severity;
        @AuraEnabled public String type;
        @AuraEnabled public String platform;
        @AuraEnabled public String evidence;
        @AuraEnabled public String suggestedAction;
    }

    public class PanelData {
        @AuraEnabled public String state;
        @AuraEnabled public Decimal readinessScore;
        @AuraEnabled public String validationStatus;
        @AuraEnabled public Datetime validationEvidenceAt;
        @AuraEnabled public Datetime validationCompletedAt;
        @AuraEnabled public Long evidenceAgeMinutes;
        @AuraEnabled public Integer criticalCount = 0;
        @AuraEnabled public Integer highCount = 0;
        @AuraEnabled public String sourceMode;
        @AuraEnabled public String affectedPlatforms;
        @AuraEnabled public Id validationRunId;
        @AuraEnabled public String executionId;
        @AuraEnabled public String uncertainty;
        @AuraEnabled public String errorCode;
        @AuraEnabled public String errorMessage;
        @AuraEnabled public String nextAction;
        @AuraEnabled public List<FindingSummary> findings = new List<FindingSummary>();
    }

    @AuraEnabled(cacheable=true)
    public static PanelData getPanel(Id recordId) {
        if (recordId == null) return error('INVALID_RECORD', 'Select an implementation record to view readiness.');
        if (!canReadPanel()) return error('ACCESS_DENIED', 'You do not have access to the readiness evidence for this implementation.');
        try {
            List<Implementation__c> implementations = [
                SELECT Id, Readiness_Score__c, Health__c, Telemetry_Mode__c, Latest_Validation_Run__c
                FROM Implementation__c
                WHERE Id = :recordId
                WITH USER_MODE
                LIMIT 1
            ];
            if (implementations.isEmpty()) return error('NOT_FOUND', 'The implementation is unavailable or you do not have access.');

            Implementation__c implementation = implementations[0];
            PanelData result = new PanelData();
            result.readinessScore = implementation.Readiness_Score__c;
            result.sourceMode = implementation.Telemetry_Mode__c;
            if (implementation.Latest_Validation_Run__c == null) return noValidation(result);
            List<Validation_Run__c> runs = [
                SELECT Id, Overall_Status__c, Evidence_At__c, Completed_At__c, Freshness_Minutes__c,
                    Telemetry_Source__c, Execution_Id__c, Window_Start__c, Window_End__c, Scope_Fingerprint__c
                FROM Validation_Run__c
                WHERE Id = :implementation.Latest_Validation_Run__c AND Implementation__c = :recordId
                WITH USER_MODE
                ORDER BY Completed_At__c DESC NULLS LAST, CreatedDate DESC
                LIMIT 1
            ];
            if (runs.isEmpty()) return noValidation(result);

            Validation_Run__c run = runs[0];
            result.validationRunId = run.Id;
            result.validationStatus = run.Overall_Status__c;
            result.validationEvidenceAt = run.Evidence_At__c;
            result.validationCompletedAt = run.Completed_At__c;
            result.executionId = run.Execution_Id__c;
            result.sourceMode = String.isBlank(run.Telemetry_Source__c) ? result.sourceMode : run.Telemetry_Source__c;
            result.evidenceAgeMinutes = run.Evidence_At__c == null ? null :
                Math.max(0L, (System.now().getTime() - run.Evidence_At__c.getTime()) / 60000);

            Set<String> platforms = new Set<String>();
            for (Validation_Finding__c finding : [
                SELECT Id, Severity__c, Type__c, Evidence__c, Suggested_Action__c, Asset__r.Platform__c
                FROM Validation_Finding__c
                WHERE Validation_Run__c = :run.Id
                    AND Severity__c IN ('Critical', 'High')
                    AND Status__c NOT IN ('Resolved', 'Dismissed')
                WITH USER_MODE
                ORDER BY CreatedDate ASC
                LIMIT 50
            ]) {
                FindingSummary summary = new FindingSummary();
                summary.id = finding.Id;
                summary.severity = finding.Severity__c;
                summary.type = finding.Type__c;
                summary.platform = finding.Asset__r == null ? null : finding.Asset__r.Platform__c;
                summary.evidence = finding.Evidence__c;
                summary.suggestedAction = finding.Suggested_Action__c;
                result.findings.add(summary);
                if (summary.severity == 'Critical') result.criticalCount++;
                if (summary.severity == 'High') result.highCount++;
                if (!String.isBlank(summary.platform)) platforms.add(summary.platform);
                if (String.isBlank(result.nextAction) && !String.isBlank(summary.suggestedAction)) result.nextAction = summary.suggestedAction;
            }
            result.affectedPlatforms = platforms.isEmpty() ? 'No affected platform recorded' : String.join(new List<String>(platforms), ', ');
            if (String.isBlank(result.nextAction)) result.nextAction = 'Review the stored validation result and findings.';

            ValidationEvidenceTimePolicy.Assessment timeAssessment = ValidationEvidenceTimePolicy.assess(run.Window_Start__c, run.Window_End__c, run.Evidence_At__c);
            Boolean scopeCurrent = TrackingScopeFingerprint.matchesCurrent(recordId, run.Scope_Fingerprint__c);
            Boolean stale = !timeAssessment.valid;
            Boolean blocked = implementation.Health__c == 'Blocked' || result.criticalCount > 0 || result.highCount > 0;
            result.state = !scopeCurrent ? 'BLOCKED' : (stale ? 'STALE' : (blocked ? 'BLOCKED' : (run.Overall_Status__c == 'Pass' ? 'SUCCESS' : 'EMPTY')));
            result.errorCode = !scopeCurrent ? 'SCOPE_REVALIDATION_REQUIRED' : (!timeAssessment.valid ? timeAssessment.code : null);
            result.uncertainty = !scopeCurrent
                ? 'The approved tracking scope changed after this validation; revalidation is required.'
                : (stale ? 'The latest stored validation fails the configured evidence-time policy; revalidation is required.'
                : 'This panel reports stored deterministic records only. It does not query local fixtures or invoke a telemetry provider.');
            if (!scopeCurrent || stale) result.nextAction = 'Revalidate the current approved tracking scope before relying on this result.';
            return result;
        } catch (Exception e) {
            return error('READINESS_DATA_UNAVAILABLE', 'Readiness evidence could not be read. Review access and stored validation records.');
        }
    }

    private static PanelData noValidation(PanelData result) {
        result.state = 'EMPTY';
        result.sourceMode = String.isBlank(result.sourceMode) ? 'Unavailable' : result.sourceMode;
        result.affectedPlatforms = 'No affected platform recorded';
        result.errorCode = 'VALIDATION_EVIDENCE_UNAVAILABLE';
        result.errorMessage = 'No persisted validation is available. The configured Core Fallback is synthetic-only and still requires a deterministic validation run.';
        result.uncertainty = 'No stored validation run exists. Core Fallback records are not Data 360 evidence.';
        result.nextAction = 'Load approved synthetic Core Fallback telemetry or complete the approved native provider setup, then run deterministic validation.';
        return result;
    }

    private static PanelData error(String code, String message) {
        PanelData result = new PanelData();
        result.state = 'ERROR';
        result.errorCode = code;
        result.errorMessage = message;
        result.sourceMode = 'Unavailable';
        result.affectedPlatforms = 'Unavailable';
        result.nextAction = 'Use the governed manual process and ask an administrator to review access or evidence availability.';
        return result;
    }

    private static Boolean canReadPanel() {
        return Schema.sObjectType.Implementation__c.isAccessible()
            && Schema.sObjectType.Implementation__c.fields.Readiness_Score__c.isAccessible()
             && Schema.sObjectType.Implementation__c.fields.Health__c.isAccessible()
             && Schema.sObjectType.Implementation__c.fields.Telemetry_Mode__c.isAccessible()
             && Schema.sObjectType.Implementation__c.fields.Latest_Validation_Run__c.isAccessible()
            && Schema.sObjectType.Validation_Run__c.isAccessible()
            && Schema.sObjectType.Validation_Run__c.fields.Overall_Status__c.isAccessible()
            && Schema.sObjectType.Validation_Run__c.fields.Evidence_At__c.isAccessible()
            && Schema.sObjectType.Validation_Run__c.fields.Completed_At__c.isAccessible()
            && Schema.sObjectType.Validation_Run__c.fields.Freshness_Minutes__c.isAccessible()
            && Schema.sObjectType.Validation_Run__c.fields.Telemetry_Source__c.isAccessible()
            && Schema.sObjectType.Validation_Run__c.fields.Execution_Id__c.isAccessible()
            && Schema.sObjectType.Validation_Run__c.fields.Window_Start__c.isAccessible()
            && Schema.sObjectType.Validation_Run__c.fields.Window_End__c.isAccessible()
            && Schema.sObjectType.Validation_Run__c.fields.Scope_Fingerprint__c.isAccessible()
            && Schema.sObjectType.Validation_Finding__c.isAccessible()
            && Schema.sObjectType.Validation_Finding__c.fields.Severity__c.isAccessible()
            && Schema.sObjectType.Validation_Finding__c.fields.Type__c.isAccessible()
            && Schema.sObjectType.Validation_Finding__c.fields.Evidence__c.isAccessible()
            && Schema.sObjectType.Validation_Finding__c.fields.Suggested_Action__c.isAccessible()
            && Schema.sObjectType.Validation_Finding__c.fields.Status__c.isAccessible()
            && Schema.sObjectType.Asset.fields.Platform__c.isAccessible();
    }
}
