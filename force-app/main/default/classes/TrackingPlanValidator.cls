/** Invocable, bulk-safe deterministic readiness action. It never calculates readiness with an LLM. */
public inherited sharing class TrackingPlanValidator {
    public class ValidationRequest {
        @InvocableVariable(required=true) public Id implementationId;
        @InvocableVariable public Id assetId;
        @InvocableVariable public String executionId;
        @InvocableVariable public Boolean persistResults;
        @InvocableVariable public Datetime windowStart;
        @InvocableVariable public Datetime windowEnd;
    }
    public class ValidationResponse {
        @InvocableVariable public Id implementationId;
        @InvocableVariable public Id validationRunId;
        @InvocableVariable public String executionId;
        @InvocableVariable public String overallStatus;
        @InvocableVariable public Decimal readinessScore;
        @InvocableVariable public Integer criticalFindings;
        @InvocableVariable public Integer findingCount;
        @InvocableVariable public Boolean ready;
        @InvocableVariable public Boolean persistenceRequested;
        @InvocableVariable public Boolean persistedAuthoritative;
        @InvocableVariable public String telemetrySource;
        @InvocableVariable public Datetime evidenceAt;
        @InvocableVariable public Datetime windowStart;
        @InvocableVariable public Datetime windowEnd;
        @InvocableVariable public List<String> findingIds;
        @InvocableVariable public List<String> findingTypes;
        @InvocableVariable public List<String> findingSeverities;
        @InvocableVariable public List<String> findingEvidenceSummaries;
        @InvocableVariable public List<String> affectedAssetIds;
        @InvocableVariable public List<String> affectedPlatforms;
        @InvocableVariable public String errorCode;
        @InvocableVariable public String errorMessage;
    }

    @InvocableMethod(label='Run Tracking Validation' description='Runs deterministic validation against normalized telemetry evidence.')
    public static List<ValidationResponse> validate(List<ValidationRequest> requests) {
        List<ValidationResponse> responses = new List<ValidationResponse>();
        if (requests == null || requests.isEmpty()) return responses;
        try {
            TelemetryEvidenceProvider provider = TelemetryEvidenceProviderFactory.getProvider();
            List<ValidationService.Evaluation> evaluations = ValidationService.evaluate(requests, provider);
            List<ValidationService.Evaluation> toPersist = new List<ValidationService.Evaluation>();
            for (Integer index = 0; index < evaluations.size(); index++) if (requests[index].persistResults == true) toPersist.add(evaluations[index]);
            Map<String, ValidationPersistenceService.PersistedResult> persistence = toPersist.isEmpty()
                ? new Map<String, ValidationPersistenceService.PersistedResult>() : ValidationPersistenceService.persist(toPersist);
            Map<Id, String> platformsByAsset = platformsFor(evaluations);
            for (ValidationService.Evaluation evaluation : evaluations) {
                ValidationResponse response = toResponse(evaluation, platformsByAsset);
                response.persistenceRequested = requests[responses.size()].persistResults == true;
                if (persistence.containsKey(evaluation.executionId)) {
                    ValidationPersistenceService.PersistedResult result = persistence.get(evaluation.executionId);
                    response.validationRunId = result.runId;
                    response.findingIds = new List<String>();
                    for (Id findingId : result.findingIds) response.findingIds.add(String.valueOf(findingId));
                    response.errorCode = result.errorCode; response.errorMessage = result.errorMessage;
                    if (result.errorCode == null && result.runId != null) {
                        response.persistedAuthoritative = true;
                    } else {
                        markPersistenceFailure(response, result.errorCode, result.errorMessage);
                    }
                } else if (response.persistenceRequested) {
                    markPersistenceFailure(response, 'PERSISTENCE_NOT_COMMITTED', 'Validation persistence was requested but no committed run was returned.');
                }
                responses.add(response);
            }
        } catch (Exception error) {
            for (ValidationRequest request : requests) responses.add(errorResponse(request, error));
        }
        return responses;
    }

    private static ValidationResponse toResponse(ValidationService.Evaluation evaluation, Map<Id, String> platformsByAsset) {
        ValidationResponse response = new ValidationResponse(); response.implementationId = evaluation.implementationId;
        response.persistedAuthoritative = false;
        response.executionId = evaluation.executionId; response.overallStatus = evaluation.overallStatus;
        response.readinessScore = evaluation.readinessScore; response.criticalFindings = evaluation.criticalFindings;
        response.findingCount = evaluation.findingCount; response.ready = evaluation.overallStatus == 'Pass' && evaluation.criticalFindings == 0;
        response.telemetrySource = evaluation.telemetrySource; response.evidenceAt = evaluation.evidenceAt;
        response.windowStart = evaluation.windowStart; response.windowEnd = evaluation.windowEnd;
        response.findingIds = new List<String>(); response.findingTypes = new List<String>(); response.findingSeverities = new List<String>();
        response.findingEvidenceSummaries = new List<String>(); response.affectedAssetIds = new List<String>(); response.affectedPlatforms = new List<String>();
        for (ValidationService.FindingDraft finding : evaluation.findings) {
            response.findingTypes.add(finding.type); response.findingSeverities.add(finding.severity);
            response.findingEvidenceSummaries.add(summary(finding.evidence)); response.affectedAssetIds.add(String.valueOf(finding.assetId));
            response.affectedPlatforms.add(platformsByAsset.get(finding.assetId));
        }
        return response;
    }
    private static void markPersistenceFailure(ValidationResponse response, String errorCode, String errorMessage) {
        response.persistedAuthoritative = false;
        response.validationRunId = null;
        response.findingIds = new List<String>();
        response.overallStatus = 'Insufficient Evidence';
        response.readinessScore = null;
        response.criticalFindings = 0;
        response.ready = false;
        response.errorCode = String.isBlank(errorCode) ? 'PERSISTENCE_NOT_COMMITTED' : errorCode;
        response.errorMessage = errorMessage;
    }
    private static Map<Id, String> platformsFor(List<ValidationService.Evaluation> evaluations) {
        Set<Id> assetIds = new Set<Id>();
        for (ValidationService.Evaluation evaluation : evaluations) for (ValidationService.FindingDraft finding : evaluation.findings) if (finding.assetId != null) assetIds.add(finding.assetId);
        Map<Id, String> results = new Map<Id, String>();
        if (!assetIds.isEmpty()) for (Asset asset : [SELECT Id, Platform__c FROM Asset WHERE Id IN :assetIds WITH USER_MODE]) results.put(asset.Id, asset.Platform__c);
        return results;
    }
    private static String summary(String evidence) { return evidence == null ? null : (evidence.length() > 255 ? evidence.substring(0, 255) : evidence); }
    private static ValidationResponse errorResponse(ValidationRequest request, Exception error) {
        ValidationResponse response = new ValidationResponse(); response.implementationId = request == null ? null : request.implementationId;
        response.persistenceRequested = request != null && request.persistResults == true;
        response.persistedAuthoritative = false;
        response.overallStatus = 'Insufficient Evidence'; response.ready = false;
        response.findingIds = new List<String>(); response.findingTypes = new List<String>(); response.findingSeverities = new List<String>();
        response.findingEvidenceSummaries = new List<String>(); response.affectedAssetIds = new List<String>(); response.affectedPlatforms = new List<String>();
        String message = error.getMessage(); Integer delimiter = message == null ? -1 : message.indexOf(':');
        response.errorCode = delimiter > 0 ? message.substring(0, delimiter) : 'VALIDATION_ERROR';
        response.errorMessage = message; return response;
    }
}
