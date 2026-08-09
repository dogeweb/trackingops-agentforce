/*
 * Completes the synthetic LumenCasa work plan and exercises the hard go-live gate.
 * The first Live attempt must fail before signoff and Task completion; the second
 * succeeds only after deterministic prerequisites are persisted.
 */
String opportunityName = 'LumenCasa Digital Analytics Rollout FY27';
List<Implementation__c> implementations = [
    SELECT Id, Status__c, Customer_Signoff__c, Tracking_Plan_Reviewed__c,
        Readiness_Score__c, Latest_Validation_Status__c, Latest_Validation_Run__c,
        Open_Blocking_Findings__c, Required_Onboarding_Tasks_Complete__c,
        Ready_For_Revalidation__c
    FROM Implementation__c
    WHERE Opportunity__r.Name = :opportunityName
      AND Account__r.Name = 'LumenCasa Italia S.p.A. (Synthetic)'
    LIMIT 2
];
System.assertEquals(1, implementations.size(), 'GO_LIVE_AMBIGUOUS_IMPLEMENTATION: Run reset before the demo.');
Implementation__c implementation = implementations[0];

Boolean controlledFailureObservedThisRun = false;
if (implementation.Status__c != 'Live') {
    Implementation__c blockedAttempt = new Implementation__c(
        Id = implementation.Id,
        Status__c = 'Live'
    );
    Database.SaveResult blockedResult = Database.update(
        new List<Implementation__c>{ blockedAttempt },
        false,
        AccessLevel.USER_MODE
    )[0];
    System.assertEquals(false, blockedResult.isSuccess(),
        'The hard go-live gate must reject Live before signoff and Task completion.');
    System.assertEquals(
        StatusCode.FIELD_CUSTOM_VALIDATION_EXCEPTION,
        blockedResult.getErrors()[0].getStatusCode(),
        'The controlled failure must come from the deterministic go-live guard.'
    );
    controlledFailureObservedThisRun = true;
}

List<Task> tasksToComplete = implementation.Status__c == 'Live' ? new List<Task>() : [
    SELECT Id, Status
    FROM Task
    WHERE Implementation__c = :implementation.Id
      AND TrackingOps_Task_Key__c != null
      AND Status != 'Completed'
];
for (Task taskRecord : tasksToComplete) taskRecord.Status = 'Completed';
if (!tasksToComplete.isEmpty()) update tasksToComplete;

implementation = [
    SELECT Id, Status__c, Customer_Signoff__c, Tracking_Plan_Reviewed__c,
        Readiness_Score__c, Latest_Validation_Status__c, Latest_Validation_Run__c,
        Open_Blocking_Findings__c, Required_Onboarding_Tasks_Complete__c,
        Ready_For_Revalidation__c
    FROM Implementation__c
    WHERE Id = :implementation.Id
];
if (implementation.Status__c != 'Live') {
    // The authoritative trigger intentionally reads committed signoff instead of trusting
    // values supplied on the same Live update. Persist signoff as its own human decision,
    // then request the governed lifecycle transition in a separate DML operation.
    implementation.Customer_Signoff__c = true;
    update implementation;
    implementation = new Implementation__c(Id = implementation.Id);
    implementation.Status__c = 'Live';
    implementation.Health__c = 'On Track';
    implementation.Actual_Go_Live__c = Date.today();
    update implementation;
}

Implementation__c liveState = [
    SELECT Id, Status__c, Health__c, Customer_Signoff__c,
        Tracking_Plan_Reviewed__c, Readiness_Score__c,
        Latest_Validation_Status__c, Open_Blocking_Findings__c,
        Required_Onboarding_Tasks_Complete__c, Ready_For_Revalidation__c,
        Actual_Go_Live__c
    FROM Implementation__c
    WHERE Id = :implementation.Id
];
System.assertEquals('Live', liveState.Status__c);
System.assertEquals('On Track', liveState.Health__c);
System.assertEquals(true, liveState.Customer_Signoff__c);
System.assertEquals(true, liveState.Tracking_Plan_Reviewed__c);
System.assertEquals(100, liveState.Readiness_Score__c);
System.assertEquals('Pass', liveState.Latest_Validation_Status__c);
System.assertEquals(0, liveState.Open_Blocking_Findings__c);
System.assertEquals(true, liveState.Required_Onboarding_Tasks_Complete__c);
System.assertEquals(true, liveState.Ready_For_Revalidation__c);

System.debug(
    LoggingLevel.WARN,
    (controlledFailureObservedThisRun
        ? 'TrackingOps hard go-live gate verified in this run. Controlled precondition failure was enforced; Implementation='
        : 'TrackingOps go-live replay verified the existing Live state; no controlled failure was attempted; Implementation=')
        + liveState.Id + ' is Live.'
);
