/*
 * TrackingOps synthetic LumenCasa governed remediation demo.
 * Uses the same server-owned pending recommendation and explicit approval
 * services exposed to Flow/Agentforce. It is idempotent for the seeded finding.
 */
String opportunityName = 'LumenCasa Digital Analytics Rollout FY27';

List<Implementation__c> implementations = [
    SELECT Id
    FROM Implementation__c
    WHERE Opportunity__r.Name = :opportunityName
    LIMIT 2
];
System.assertEquals(1, implementations.size(), 'APPROVAL_AMBIGUOUS_IMPLEMENTATION: Run reset before the demo.');
Implementation__c implementation = implementations[0];

List<Validation_Finding__c> findings = [
    SELECT Id, Status__c
    FROM Validation_Finding__c
    WHERE Implementation__c = :implementation.Id
      AND Type__c = 'Missing Property'
      AND Severity__c = 'Critical'
    ORDER BY CreatedDate DESC
    LIMIT 2
];
System.assertEquals(1, findings.size(), 'APPROVAL_STAGE_INVALID: Expected exactly one seeded Critical Missing Property finding. Run reset before this stage.');
Validation_Finding__c finding = findings[0];
System.assertEquals('Open', finding.Status__c,
    'APPROVAL_STAGE_INVALID: The seeded finding is no longer open. Reset before starting a new approval demo.');

List<Agent_Recommendation__c> completed = [
    SELECT Id, Case__c, Created_Task_Id__c, Decision__c, Execution_Status__c
    FROM Agent_Recommendation__c
    WHERE Validation_Finding__c = :finding.Id
      AND Decision__c = 'Approved'
      AND Execution_Status__c = 'Succeeded'
    ORDER BY CreatedDate DESC
    LIMIT 1
];

Id recommendationId;
Id caseId;
Id taskId;

if (completed.isEmpty()) {
    RemediationApprovalService.PendingRequest pendingRequest =
        new RemediationApprovalService.PendingRequest();
    pendingRequest.implementationId = implementation.Id;
    pendingRequest.findingId = finding.Id;

    RemediationApprovalService.Result pending =
        RemediationRecommendationService.create(
            new List<RemediationApprovalService.PendingRequest>{ pendingRequest }
        )[0];
    System.assertEquals(
        'Pending Approval',
        pending.outcome,
        pending.errorMessage == null ? 'Pending recommendation creation failed.' : pending.errorMessage
    );

    // This explicit decision is the consequential-write approval boundary.
    RemediationApprovalService.DecisionRequest approval =
        new RemediationApprovalService.DecisionRequest();
    approval.recommendationId = pending.recommendationId;
    approval.decision = 'Approve';
    approval.approvalNonce = pending.approvalNonce;
    approval.recommendationVersion = pending.recommendationVersion;

    RemediationApprovalService.Result executed =
        RemediationApprovalService.decideAndExecute(
            new List<RemediationApprovalService.DecisionRequest>{ approval }
        )[0];
    System.assertEquals(
        'Succeeded',
        executed.outcome,
        executed.errorMessage == null ? 'Approved remediation execution failed.' : executed.errorMessage
    );
    recommendationId = executed.recommendationId;
    caseId = executed.caseId;
    taskId = executed.taskId;
} else {
    recommendationId = completed[0].Id;
    caseId = completed[0].Case__c;
    System.assert(String.isNotBlank(completed[0].Created_Task_Id__c), 'APPROVAL_REPLAY_INVALID: Completed recommendation has no Task audit ID.');
    taskId = Id.valueOf(completed[0].Created_Task_Id__c);
}

System.assertEquals(1, [
    SELECT COUNT()
    FROM Case
    WHERE Agent_Recommendation__c = :recommendationId
]);
System.assertEquals(1, [
    SELECT COUNT()
    FROM Task
    WHERE Agent_Recommendation__c = :recommendationId
]);

System.debug(
    LoggingLevel.WARN,
    (completed.isEmpty() ? 'TrackingOps governed remediation executed.' : 'TrackingOps governed remediation replay reused the prior approved execution.')
        + ' Recommendation=' + recommendationId + ', Case=' + caseId + ', Task=' + taskId + '.'
);
