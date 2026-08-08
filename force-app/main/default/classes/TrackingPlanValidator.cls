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
            for (ValidationService.Evaluation evaluation : evaluations) {
                ValidationResponse response = toResponse(evaluation);
                if (persistence.containsKey(evaluation.executionId)) response.validationRunId = persistence.get(evaluation.executionId).runId;
                responses.add(response);
            }
        } catch (Exception error) {
            for (ValidationRequest request : requests) responses.add(errorResponse(request, error));
        }
        return responses;
    }

    private static ValidationResponse toResponse(ValidationService.Evaluation evaluation) {
        ValidationResponse response = new ValidationResponse(); response.implementationId = evaluation.implementationId;
        response.executionId = evaluation.executionId; response.overallStatus = evaluation.overallStatus;
        response.readinessScore = evaluation.readinessScore; response.criticalFindings = evaluation.criticalFindings;
        response.findingCount = evaluation.findingCount; response.ready = evaluation.overallStatus == 'Pass' && evaluation.criticalFindings == 0;
        return response;
    }
    private static ValidationResponse errorResponse(ValidationRequest request, Exception error) {
        ValidationResponse response = new ValidationResponse(); response.implementationId = request == null ? null : request.implementationId;
        response.overallStatus = 'Insufficient Evidence'; response.ready = false;
        String message = error.getMessage(); Integer delimiter = message == null ? -1 : message.indexOf(':');
        response.errorCode = delimiter > 0 ? message.substring(0, delimiter) : 'VALIDATION_ERROR';
        response.errorMessage = message; return response;
    }
}
