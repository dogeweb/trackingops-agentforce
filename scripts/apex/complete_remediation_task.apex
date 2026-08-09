/* Completes only the governed remediation Task; this requests readiness reconciliation but never validates or launches. */
List<Task> remediationTasks = [
    SELECT Id, Status, Implementation__c
    FROM Task
    WHERE Implementation__r.Opportunity__r.Name = 'LumenCasa Digital Analytics Rollout FY27'
      AND Agent_Recommendation__c != null
    LIMIT 2
];
System.assertEquals(1, remediationTasks.size(), 'REMEDIATION_TASK_AMBIGUOUS: Run reset, seed, and approved remediation first.');
Task remediationTask = remediationTasks[0];
remediationTask.Status = 'Completed';
update remediationTask;

Implementation__c implementation = [
    SELECT Status__c, Health__c, Latest_Validation_Status__c, Ready_For_Revalidation__c
    FROM Implementation__c WHERE Id = :remediationTask.Implementation__c
];
System.assertNotEquals('Live', implementation.Status__c, 'TASK_SCOPE_BYPASS: Completing work must not launch the implementation.');
System.assertEquals('Fail', implementation.Latest_Validation_Status__c, 'TASK_SCOPE_BYPASS: Task completion must not fabricate revalidation.');
System.assertEquals('Blocked', implementation.Health__c, 'TASK_SCOPE_BYPASS: Health remains blocked until authoritative corrected evidence passes.');
System.debug(LoggingLevel.WARN, 'TrackingOps remediation Task completed; validation and go-live remain separate governed actions.');
