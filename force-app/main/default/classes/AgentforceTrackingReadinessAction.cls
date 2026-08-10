/**
 * Read-only Agentforce action over the latest persisted cross-asset validation evidence.
 * A root Implementation is first resolved in USER_MODE. Only then may this class broker the
 * bounded readiness graph in system context for that already-authorized root ID.
 */
public without sharing class AgentforceTrackingReadinessAction {
    private static final String FINDING_SCHEMA_VERSION = '1.0';
    private static final Integer MAX_FINDINGS = 50;

    public class Request {
        @InvocableVariable(required=true)
        public String implementationReference;
    }
    public class Response {
        @InvocableVariable public Id implementationId;
        @InvocableVariable public String implementationName;
        @InvocableVariable public String health;
        @InvocableVariable public Decimal readinessScore;
        @InvocableVariable public String readinessStatus;
        @InvocableVariable public Boolean authoritative;
        @InvocableVariable public Id validationRunId;
        @InvocableVariable public String executionId;
        @InvocableVariable public Datetime evidenceTimestamp;
        @InvocableVariable public String provider;
        @InvocableVariable public Boolean currentScopeAuthoritative;
        @InvocableVariable public Boolean timestampAuthoritative;
        @InvocableVariable public String timestampAuthorityCode;
        @InvocableVariable public Integer openCriticalBlockers;
        @InvocableVariable public Integer openHighBlockers;
        @InvocableVariable public String findingsJson;
        @InvocableVariable public Boolean findingsTruncated;
        @InvocableVariable public Boolean goLiveEligible;
        @InvocableVariable public List<String> goLiveReasonCodes;
        @InvocableVariable public String uncertainty;
        @InvocableVariable public String errorCode;
        @InvocableVariable public String errorMessage;
    }
    public class FindingEnvelope {
        public String schemaVersion = FINDING_SCHEMA_VERSION;
        public Boolean truncated = false;
        public Integer returnedCount = 0;
        public List<FindingItem> findings = new List<FindingItem>();
    }
    public class FindingItem {
        public Id id;
        public String type;
        public String severity;
        public String evidence;
        public String businessImpact;
        public String suggestedAction;
        public Decimal confidence;
        public Id assetId;
        public String assetName;
        public String platform;
    }
    private class Resolution {
        public Id implementationId;
        public String errorCode;
        public String errorMessage;
    }
    private class FindingRead {
        public FindingEnvelope envelope = new FindingEnvelope();
        public Integer criticalCount = 0;
        public Integer highCount = 0;
    }

    @InvocableMethod(label='Read Latest TrackingOps Readiness' description='Reads the latest persisted deterministic validation and current open findings without changing Salesforce data.')
    public static List<Response> run(List<Request> requests) {
        List<Response> outputs = initializedResponses(requests == null ? 0 : requests.size());
        if (requests == null || requests.isEmpty()) return outputs;

        Map<String, String> referencesByKey = uniqueReferences(requests, outputs);
        Map<String, Resolution> resolutions = resolveReferences(referencesByKey);
        Set<Id> implementationIds = new Set<Id>();
        for (Resolution resolution : resolutions.values()) {
            if (resolution.implementationId != null) implementationIds.add(resolution.implementationId);
        }
        Map<Id, Response> readinessByImplementation = readReadiness(implementationIds);

        for (Integer index = 0; index < requests.size(); index++) {
            if (outputs[index].errorCode != null) continue;
            String key = normalized(requests[index].implementationReference);
            Resolution resolution = resolutions.get(key);
            if (resolution == null || resolution.implementationId == null) {
                fail(outputs[index], resolution == null ? 'IMPLEMENTATION_NOT_FOUND' : resolution.errorCode,
                    resolution == null ? 'No visible implementation matches the supplied ID or telemetry key.' : resolution.errorMessage);
            } else {
                outputs[index] = readinessByImplementation.get(resolution.implementationId);
            }
        }
        return outputs;
    }

    private static Map<String, String> uniqueReferences(List<Request> requests, List<Response> outputs) {
        Map<String, String> references = new Map<String, String>();
        for (Integer index = 0; index < requests.size(); index++) {
            String reference = requests[index] == null ? null : requests[index].implementationReference;
            if (String.isBlank(reference)) {
                fail(outputs[index], 'INVALID_INPUT', 'An Implementation ID or telemetry key is required.');
                continue;
            }
            reference = reference.trim();
            if (reference.length() > 255) {
                fail(outputs[index], 'INVALID_INPUT', 'The Implementation ID or telemetry key exceeds 255 characters.');
                continue;
            }
            references.put(normalized(reference), reference);
        }
        return references;
    }

    private static Map<String, Resolution> resolveReferences(Map<String, String> referencesByKey) {
        Map<String, Resolution> results = new Map<String, Resolution>();
        if (referencesByKey.isEmpty()) return results;
        Set<Id> ids = new Set<Id>();
        Set<String> telemetryKeys = new Set<String>();
        for (String reference : referencesByKey.values()) {
            Id parsedId = implementationId(reference);
            if (parsedId == null) telemetryKeys.add(reference);
            else ids.add(parsedId);
        }
        List<Implementation__c> exactCandidates = [
            SELECT Id, Telemetry_Key__c
            FROM Implementation__c
            WHERE Id IN :ids OR Telemetry_Key__c IN :telemetryKeys
            WITH USER_MODE
        ];
        Map<String, Set<Id>> exactMatches = exactMatchesByReference(referencesByKey, exactCandidates);
        for (String key : referencesByKey.keySet()) {
            Set<Id> matches = exactMatches.get(key);
            if (matches != null && matches.size() == 1) results.put(key, resolved(matches.iterator().next()));
            else results.put(key, failedResolution('IMPLEMENTATION_NOT_FOUND', 'No visible implementation matches the supplied ID or telemetry key.'));
        }
        return results;
    }

    private static Map<String, Set<Id>> exactMatchesByReference(Map<String, String> referencesByKey, List<Implementation__c> candidates) {
        Map<String, Set<Id>> matches = new Map<String, Set<Id>>();
        for (String key : referencesByKey.keySet()) {
            String reference = referencesByKey.get(key);
            Id parsedId = implementationId(reference);
            for (Implementation__c candidate : candidates) {
                Boolean matched = parsedId == candidate.Id || normalized(candidate.Telemetry_Key__c) == key;
                if (matched) {
                    if (!matches.containsKey(key)) matches.put(key, new Set<Id>());
                    matches.get(key).add(candidate.Id);
                }
            }
        }
        return matches;
    }

    private static Map<Id, Response> readReadiness(Set<Id> implementationIds) {
        Map<Id, Response> results = new Map<Id, Response>();
        if (implementationIds.isEmpty()) return results;
        Map<Id, Implementation__c> implementations = new Map<Id, Implementation__c>([
            SELECT Id, Name, Health__c FROM Implementation__c WHERE Id IN :implementationIds WITH SYSTEM_MODE
        ]);
        Map<Id, Validation_Run__c> latestRuns = new Map<Id, Validation_Run__c>();
        for (Validation_Run__c runRecord : [
            SELECT Id, Implementation__c, Execution_Id__c, Overall_Status__c, Coverage_Percent__c,
                Evidence_At__c, Telemetry_Source__c, Window_Start__c, Window_End__c, Scope_Fingerprint__c
            FROM Validation_Run__c
            WHERE Implementation__c IN :implementationIds AND Asset__c = NULL
            WITH SYSTEM_MODE
            ORDER BY Completed_At__c DESC NULLS LAST, CreatedDate DESC
        ]) {
            if (!latestRuns.containsKey(runRecord.Implementation__c)) latestRuns.put(runRecord.Implementation__c, runRecord);
        }
        Map<Id, FindingRead> findingsByImplementation = findingsFor(latestRuns);
        // Root IDs were resolved in USER_MODE before this trusted, read-only graph assessment.
        Map<Id, ImplementationLiveGateAssessment.Result> gates = ImplementationLiveGateAssessment.assessAuthorizedReadRoots(implementationIds);
        for (Id implementationId : implementationIds) {
            results.put(implementationId, responseFor(implementations.get(implementationId), latestRuns.get(implementationId),
                findingsByImplementation.get(implementationId), gates.get(implementationId)));
        }
        return results;
    }

    private static Map<Id, FindingRead> findingsFor(Map<Id, Validation_Run__c> latestRuns) {
        Map<Id, FindingRead> results = new Map<Id, FindingRead>();
        Map<Id, Id> implementationByRun = new Map<Id, Id>();
        for (Id implementationId : latestRuns.keySet()) implementationByRun.put(latestRuns.get(implementationId).Id, implementationId);
        Set<Id> runIds = implementationByRun.keySet();
        Map<Id, Integer> totalByImplementation = new Map<Id, Integer>();
        if (runIds.isEmpty()) return results;
        for (AggregateResult item : [
            SELECT Implementation__c implementationId, Validation_Run__c runId, Severity__c severity, COUNT(Id) findingCount
            FROM Validation_Finding__c
            WHERE Validation_Run__c IN :runIds AND Status__c IN ('Open', 'Remediating')
            WITH SYSTEM_MODE GROUP BY Implementation__c, Validation_Run__c, Severity__c
        ]) {
            Id implementationId = (Id) item.get('implementationId');
            Id runId = (Id) item.get('runId');
            if (implementationByRun.get(runId) != implementationId) continue;
            Integer count = (Integer) item.get('findingCount');
            totalByImplementation.put(implementationId, (totalByImplementation.containsKey(implementationId) ? totalByImplementation.get(implementationId) : 0) + count);
            if (!results.containsKey(implementationId)) results.put(implementationId, new FindingRead());
            if ((String) item.get('severity') == 'Critical') results.get(implementationId).criticalCount += count;
            if ((String) item.get('severity') == 'High') results.get(implementationId).highCount += count;
        }
        for (Validation_Finding__c finding : [
            SELECT Id, Implementation__c, Validation_Run__c, Type__c, Severity__c, Evidence__c, Business_Impact__c,
                Suggested_Action__c, Confidence__c, Asset__c, Asset__r.Name, Asset__r.Platform__c
            FROM Validation_Finding__c
            WHERE Validation_Run__c IN :runIds AND Status__c IN ('Open', 'Remediating')
            WITH SYSTEM_MODE
            ORDER BY Implementation__c, CreatedDate ASC, Id ASC
            LIMIT 10000
        ]) {
            if (implementationByRun.get(finding.Validation_Run__c) != finding.Implementation__c) continue;
            if (!results.containsKey(finding.Implementation__c)) results.put(finding.Implementation__c, new FindingRead());
            FindingEnvelope envelope = results.get(finding.Implementation__c).envelope;
            if (envelope.findings.size() >= MAX_FINDINGS) continue;
            FindingItem item = new FindingItem();
            item.id = finding.Id; item.type = finding.Type__c; item.severity = finding.Severity__c;
            item.evidence = finding.Evidence__c; item.businessImpact = finding.Business_Impact__c;
            item.suggestedAction = finding.Suggested_Action__c; item.confidence = finding.Confidence__c;
            item.assetId = finding.Asset__c; item.assetName = finding.Asset__r == null ? null : finding.Asset__r.Name;
            item.platform = finding.Asset__r == null ? null : finding.Asset__r.Platform__c;
            envelope.findings.add(item);
        }
        for (Id implementationId : latestRuns.keySet()) {
            if (!results.containsKey(implementationId)) results.put(implementationId, new FindingRead());
            FindingEnvelope envelope = results.get(implementationId).envelope;
            envelope.returnedCount = envelope.findings.size();
            envelope.truncated = totalByImplementation.containsKey(implementationId) && totalByImplementation.get(implementationId) > envelope.returnedCount;
        }
        return results;
    }

    private static Response responseFor(Implementation__c implementation, Validation_Run__c runRecord, FindingRead findingRead, ImplementationLiveGateAssessment.Result gate) {
        Response output = initializedResponse();
        output.implementationId = implementation.Id; output.implementationName = implementation.Name; output.health = implementation.Health__c;
        FindingEnvelope findings = findingRead == null ? new FindingEnvelope() : findingRead.envelope;
        output.findingsJson = JSON.serialize(findings); output.findingsTruncated = findings.truncated;
        output.openCriticalBlockers = findingRead == null ? 0 : findingRead.criticalCount;
        output.openHighBlockers = findingRead == null ? 0 : findingRead.highCount;
        if (runRecord == null) {
            output.readinessStatus = 'Insufficient Evidence'; output.timestampAuthorityCode = 'AUTHORITATIVE_RUN_MISSING';
            output.goLiveReasonCodes.add('AUTHORITATIVE_RUN_MISSING');
            output.uncertainty = 'No caller-visible persisted cross-asset validation run is available.';
        } else {
            output.validationRunId = runRecord.Id; output.executionId = runRecord.Execution_Id__c;
            output.readinessScore = runRecord.Coverage_Percent__c; output.readinessStatus = runRecord.Overall_Status__c;
            output.evidenceTimestamp = runRecord.Evidence_At__c; output.provider = runRecord.Telemetry_Source__c;
            output.currentScopeAuthoritative = gate != null && gate.currentScopeAuthoritative;
            ValidationEvidenceTimePolicy.Assessment timeAssessment = ValidationEvidenceTimePolicy.assess(runRecord.Window_Start__c, runRecord.Window_End__c, runRecord.Evidence_At__c);
            output.timestampAuthoritative = timeAssessment.valid; output.timestampAuthorityCode = timeAssessment.code;
            output.authoritative = output.currentScopeAuthoritative && output.timestampAuthoritative;
            addVisibleRunReasons(output, runRecord, timeAssessment);
            if (output.openCriticalBlockers > 0 || output.openHighBlockers > 0) output.goLiveReasonCodes.add('OPEN_BLOCKING_FINDINGS');
            output.uncertainty = output.authoritative
                ? 'Latest persisted deterministic evidence only; Core Fallback is synthetic and is not Data 360.'
                : 'The latest persisted result is not currently authoritative for scope or timestamp.';
        }
        output.goLiveEligible = gate != null && gate.eligible;
        if (!output.goLiveEligible && hasAdditionalLifecycleReason(gate, output.goLiveReasonCodes)) output.goLiveReasonCodes.add('LIFECYCLE_PREREQUISITES_REQUIRED');
        return output;
    }

    private static void addVisibleRunReasons(Response output, Validation_Run__c runRecord, ValidationEvidenceTimePolicy.Assessment timeAssessment) {
        TrackingOps_Config__mdt config = TrackingOps_Config__mdt.getInstance('Default');
        if (!output.currentScopeAuthoritative) output.goLiveReasonCodes.add('SCOPE_REVALIDATION_REQUIRED');
        if (runRecord.Overall_Status__c != 'Pass') output.goLiveReasonCodes.add('LATEST_VALIDATION_NOT_PASS');
        if (runRecord.Telemetry_Source__c != 'Core Fallback' && runRecord.Telemetry_Source__c != 'Data 360') output.goLiveReasonCodes.add('SOURCE_NOT_AUTHORIZED');
        if (config == null) output.goLiveReasonCodes.add('CONFIGURATION_UNAVAILABLE');
        else if (runRecord.Coverage_Percent__c == null || runRecord.Coverage_Percent__c < config.Readiness_Threshold__c) output.goLiveReasonCodes.add('READINESS_BELOW_THRESHOLD');
        if (!timeAssessment.valid && !output.goLiveReasonCodes.contains(timeAssessment.code)) output.goLiveReasonCodes.add(timeAssessment.code);
    }

    private static Boolean hasAdditionalLifecycleReason(ImplementationLiveGateAssessment.Result gate, List<String> visibleReasons) {
        if (gate == null) return true;
        for (String reason : gate.reasonCodes) if (!visibleReasons.contains(reason)) return true;
        return false;
    }

    private static List<Response> initializedResponses(Integer size) {
        List<Response> outputs = new List<Response>();
        for (Integer index = 0; index < size; index++) outputs.add(initializedResponse());
        return outputs;
    }
    private static Response initializedResponse() {
        Response output = new Response(); output.authoritative = false; output.goLiveEligible = false;
        output.currentScopeAuthoritative = false; output.timestampAuthoritative = false;
        output.openCriticalBlockers = 0; output.openHighBlockers = 0; output.findingsTruncated = false;
        output.findingsJson = JSON.serialize(new FindingEnvelope()); output.goLiveReasonCodes = new List<String>();
        return output;
    }
    private static Resolution resolved(Id implementationId) { Resolution result = new Resolution(); result.implementationId = implementationId; return result; }
    private static Resolution failedResolution(String code, String message) { Resolution result = new Resolution(); result.errorCode = code; result.errorMessage = message; return result; }
    private static void fail(Response output, String code, String message) {
        output.readinessStatus = 'Insufficient Evidence'; output.errorCode = code; output.errorMessage = message;
        output.uncertainty = 'No readiness or record-existence conclusion may be inferred from this result.';
    }
    private static String normalized(String value) { return String.isBlank(value) ? null : value.trim().toLowerCase(); }
    private static Id implementationId(String reference) {
        if (!Pattern.matches('^[a-zA-Z0-9]{15}(?:[a-zA-Z0-9]{3})?$', reference)) return null;
        try { Id candidate = Id.valueOf(reference); return candidate.getSObjectType() == Implementation__c.SObjectType ? candidate : null; }
        catch (Exception ignored) { return null; }
    }
}
