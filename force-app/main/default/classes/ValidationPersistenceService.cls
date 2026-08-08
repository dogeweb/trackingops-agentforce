/** Bulk persistence boundary for immutable validation runs, finding lifecycle, and authoritative readiness state. */
public inherited sharing class ValidationPersistenceService {
    public class PersistedResult { public Id runId; public Boolean reused; }

    public static Map<String, PersistedResult> persist(List<ValidationService.Evaluation> evaluations) {
        Map<String, ValidationService.Evaluation> unique = new Map<String, ValidationService.Evaluation>();
        for (ValidationService.Evaluation evaluation : evaluations) unique.put(evaluation.executionId, evaluation);
        assertAccess();
        Map<String, Validation_Run__c> runsByExecution = new Map<String, Validation_Run__c>();
        for (Validation_Run__c run : (List<Validation_Run__c>) Security.stripInaccessible(AccessType.READABLE, [SELECT Id, Execution_Id__c FROM Validation_Run__c WHERE Execution_Id__c IN :unique.keySet() WITH USER_MODE]).getRecords()) runsByExecution.put(run.Execution_Id__c, run);
        List<Validation_Run__c> runsToInsert = new List<Validation_Run__c>();
        for (ValidationService.Evaluation evaluation : unique.values()) if (!runsByExecution.containsKey(evaluation.executionId)) runsToInsert.add(new Validation_Run__c(Name = 'Validation ' + evaluation.executionId, Implementation__c = evaluation.implementationId, Asset__c = evaluation.assetId, Execution_Id__c = evaluation.executionId, Started_At__c = evaluation.windowStart, Completed_At__c = evaluation.completedAt, Window_Start__c = evaluation.windowStart, Window_End__c = evaluation.windowEnd, Coverage_Percent__c = evaluation.coveragePercent, Duplicate_Rate__c = evaluation.duplicateRate, Freshness_Minutes__c = evaluation.freshnessMinutes, Overall_Status__c = evaluation.overallStatus, Telemetry_Source__c = evaluation.telemetrySource, Evidence_At__c = evaluation.evidenceAt, External_Evidence_Ids__c = evaluation.externalEvidenceIds));
        insertCreatable(runsToInsert); for (Validation_Run__c run : runsToInsert) runsByExecution.put(run.Execution_Id__c, run);
        Set<String> insertedExecutions = new Set<String>(); for (Validation_Run__c run : runsToInsert) insertedExecutions.add(run.Execution_Id__c);
        List<Validation_Finding__c> findingsToInsert = new List<Validation_Finding__c>();
        for (String executionId : insertedExecutions) for (ValidationService.FindingDraft draft : unique.get(executionId).findings) findingsToInsert.add(new Validation_Finding__c(Name = draft.type + ' ' + executionId, Validation_Run__c = runsByExecution.get(executionId).Id, Tracking_Requirement__c = draft.requirementId, Implementation__c = unique.get(executionId).implementationId, Asset__c = draft.assetId, Type__c = draft.type, Severity__c = draft.severity, Evidence__c = draft.evidence, Business_Impact__c = draft.businessImpact, Suggested_Action__c = draft.suggestedAction, Confidence__c = draft.confidence, Status__c = 'Open'));
        insertCreatable(findingsToInsert);
        Map<Id, String> authoritativeExecutionByImplementation = authoritativeExecutions(unique, insertedExecutions);
        reconcilePriorFindings(authoritativeExecutionByImplementation, unique, runsByExecution);
        updateImplementations(authoritativeExecutionByImplementation, unique, runsByExecution);
        Map<String, PersistedResult> results = new Map<String, PersistedResult>();
        for (String executionId : unique.keySet()) { PersistedResult result = new PersistedResult(); result.runId = runsByExecution.get(executionId).Id; result.reused = !insertedExecutions.contains(executionId); results.put(executionId, result); }
        return results;
    }

    private static Map<Id, String> authoritativeExecutions(Map<String, ValidationService.Evaluation> evaluations, Set<String> inserted) {
        Map<Id, String> selected = new Map<Id, String>();
        for (String executionId : inserted) { ValidationService.Evaluation candidate = evaluations.get(executionId); if (candidate.assetId != null) continue; String prior = selected.get(candidate.implementationId); if (prior == null || newer(candidate, evaluations.get(prior))) selected.put(candidate.implementationId, executionId); }
        return selected;
    }
    private static Boolean newer(ValidationService.Evaluation candidate, ValidationService.Evaluation prior) { if (candidate.completedAt != prior.completedAt) return candidate.completedAt > prior.completedAt; return candidate.executionId > prior.executionId; }

    private static void reconcilePriorFindings(Map<Id, String> executionByImplementation, Map<String, ValidationService.Evaluation> evaluations, Map<String, Validation_Run__c> runs) {
        if (executionByImplementation.isEmpty()) return;
        Set<Id> implementationIds = executionByImplementation.keySet(); Set<Id> currentRunIds = new Set<Id>(); Map<Id, Set<String>> signaturesByImplementation = new Map<Id, Set<String>>();
        for (Id implementationId : implementationIds) { String executionId = executionByImplementation.get(implementationId); currentRunIds.add(runs.get(executionId).Id); Set<String> signatures = new Set<String>(); for (ValidationService.FindingDraft draft : evaluations.get(executionId).findings) signatures.add(signature(draft.requirementId, draft.assetId, draft.type)); signaturesByImplementation.put(implementationId, signatures); }
        List<Validation_Finding__c> updates = new List<Validation_Finding__c>();
        for (Validation_Finding__c prior : (List<Validation_Finding__c>) Security.stripInaccessible(AccessType.READABLE, [SELECT Id, Implementation__c, Tracking_Requirement__c, Asset__c, Type__c, Status__c FROM Validation_Finding__c WHERE Implementation__c IN :implementationIds AND Status__c IN ('Open', 'Remediating') AND Validation_Run__c NOT IN :currentRunIds WITH USER_MODE]).getRecords()) {
            prior.Status__c = signaturesByImplementation.get(prior.Implementation__c).contains(signature(prior.Tracking_Requirement__c, prior.Asset__c, prior.Type__c)) ? 'Superseded' : 'Resolved'; updates.add(prior);
        }
        updateUpdatable(updates);
    }
    private static String signature(Id requirementId, Id assetId, String type) { return String.valueOf(requirementId) + '|' + String.valueOf(assetId) + '|' + type; }

    private static void updateImplementations(Map<Id, String> executionByImplementation, Map<String, ValidationService.Evaluation> evaluations, Map<String, Validation_Run__c> runs) {
        if (executionByImplementation.isEmpty()) return;
        Map<Id, Integer> blocking = new Map<Id, Integer>(); Map<Id, Integer> critical = new Map<Id, Integer>();
        for (Validation_Finding__c finding : (List<Validation_Finding__c>) Security.stripInaccessible(AccessType.READABLE, [SELECT Implementation__c, Severity__c FROM Validation_Finding__c WHERE Implementation__c IN :executionByImplementation.keySet() AND Status__c IN ('Open', 'Remediating') AND Severity__c IN ('Critical', 'High') WITH USER_MODE]).getRecords()) {
            Integer count = blocking.containsKey(finding.Implementation__c) ? blocking.get(finding.Implementation__c) : 0;
            blocking.put(finding.Implementation__c, count + 1);
            if (finding.Severity__c == 'Critical') critical.put(finding.Implementation__c, (critical.containsKey(finding.Implementation__c) ? critical.get(finding.Implementation__c) : 0) + 1);
        }
        List<Implementation__c> updates = new List<Implementation__c>();
        for (Id implementationId : executionByImplementation.keySet()) { ValidationService.Evaluation evaluation = evaluations.get(executionByImplementation.get(implementationId)); Implementation__c updateRecord = new Implementation__c(Id = implementationId, Readiness_Score__c = evaluation.readinessScore, Critical_Findings__c = critical.containsKey(implementationId) ? critical.get(implementationId) : 0, Open_Blocking_Findings__c = blocking.containsKey(implementationId) ? blocking.get(implementationId) : 0, Last_Validation_At__c = evaluation.completedAt, Latest_Validation_Status__c = evaluation.overallStatus, Latest_Validation_Run__c = runs.get(evaluation.executionId).Id, Latest_Evidence_At__c = evaluation.evidenceAt); if (evaluation.telemetrySource == 'Core Fallback') updateRecord.Telemetry_Mode__c = 'Core Fallback'; updates.add(updateRecord); }
        updateUpdatable(updates);
    }
    private static void insertCreatable(List<SObject> records) { if (records.isEmpty()) return; SObjectAccessDecision decision = Security.stripInaccessible(AccessType.CREATABLE, records); Database.insert(decision.getRecords(), true, AccessLevel.USER_MODE); }
    private static void updateUpdatable(List<SObject> records) { if (records.isEmpty()) return; SObjectAccessDecision decision = Security.stripInaccessible(AccessType.UPDATABLE, records); Database.update(decision.getRecords(), true, AccessLevel.USER_MODE); }
    private static void assertAccess() { if (!Schema.sObjectType.Validation_Run__c.isCreateable() || !Schema.sObjectType.Validation_Finding__c.isCreateable() || !Schema.sObjectType.Validation_Finding__c.isUpdateable() || !Schema.sObjectType.Implementation__c.isUpdateable()) throw new ValidationService.ValidationException('ACCESS_DENIED: Required validation persistence access is missing.'); }
}
