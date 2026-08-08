/** Invocable boundary that creates a server-owned pending recommendation before a Screen Flow decision. */
public inherited sharing class RemediationRecommendationService {
    @InvocableMethod(label='Create Pending TrackingOps Remediation' description='Creates the immutable server snapshot used by the approval screen.')
    public static List<RemediationApprovalService.Result> create(List<RemediationApprovalService.PendingRequest> requests) {
        return RemediationApprovalService.createPending(requests);
    }
}
