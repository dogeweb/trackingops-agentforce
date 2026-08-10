/** Immediate-confirmation execution boundary. Approval is fixed server-side; no consequential fields are caller-controlled. */
public inherited sharing class AgentforceRemediationExecuteAction {
    public class Request {
        @InvocableVariable(required=true) public Id recommendationId;
        @InvocableVariable(required=true) public String approvalNonce;
        @InvocableVariable(required=true) public Decimal version;
    }
    public class Response {
        @InvocableVariable public Id recommendationId;
        @InvocableVariable public Id caseId;
        @InvocableVariable public Id taskId;
        @InvocableVariable public String outcome;
        @InvocableVariable public String errorCode;
        @InvocableVariable public String errorMessage;
    }

    @InvocableMethod(label='Execute Confirmed TrackingOps Remediation' description='Executes a server-owned pending remediation after supported immediate confirmation.')
    public static List<Response> execute(List<Request> requests) {
        List<RemediationApprovalService.DecisionRequest> delegated = new List<RemediationApprovalService.DecisionRequest>();
        if (requests != null) for (Request request : requests) {
            RemediationApprovalService.DecisionRequest decision = new RemediationApprovalService.DecisionRequest();
            if (request != null) {
                decision.recommendationId = request.recommendationId;
                decision.approvalNonce = request.approvalNonce;
                decision.recommendationVersion = request.version;
            }
            decision.decision = 'Approve';
            delegated.add(decision);
        }
        List<RemediationApprovalService.Result> serviceResults = RemediationApprovalService.decideAndExecute(delegated);
        List<Response> outputs = new List<Response>();
        for (RemediationApprovalService.Result serviceResult : serviceResults) {
            Response output = new Response();
            output.recommendationId = serviceResult.recommendationId;
            output.caseId = serviceResult.caseId;
            output.taskId = serviceResult.taskId;
            output.outcome = serviceResult.outcome;
            output.errorCode = serviceResult.errorCode;
            output.errorMessage = serviceResult.errorMessage;
            if (output.outcome == 'Succeeded' && (output.caseId == null || output.taskId == null)) {
                output.outcome = 'Failed'; output.errorCode = 'WORK_ID_UNAVAILABLE';
                output.errorMessage = 'The remediation service did not return committed Case and Task IDs.';
            }
            outputs.add(output);
        }
        return outputs;
    }
}
