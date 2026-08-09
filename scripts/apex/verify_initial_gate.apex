/* Controlled failure: caller-supplied readiness fields cannot replace authoritative persisted evidence. */
List<Implementation__c> implementations = [
    SELECT Id, Status__c, Latest_Validation_Status__c, Readiness_Score__c
    FROM Implementation__c
    WHERE Opportunity__r.Name = 'LumenCasa Digital Analytics Rollout FY27'
      AND Account__r.Name = 'LumenCasa Italia S.p.A. (Synthetic)'
    LIMIT 2
];
System.assertEquals(1, implementations.size(), 'INITIAL_GATE_AMBIGUOUS_IMPLEMENTATION: Run reset and seed first.');
Implementation__c current = implementations[0];
System.assertEquals('Fail', current.Latest_Validation_Status__c, 'INITIAL_GATE_STAGE_INVALID: Expected the authoritative initial Fail.');

Implementation__c forgedAttempt = new Implementation__c(
    Id = current.Id,
    Status__c = 'Live',
    Readiness_Score__c = 100,
    Latest_Validation_Status__c = 'Pass',
    Customer_Signoff__c = true,
    Tracking_Plan_Reviewed__c = true,
    Required_Onboarding_Tasks_Complete__c = true,
    Ready_For_Revalidation__c = true
);
Database.SaveResult result = Database.update(new List<Implementation__c>{ forgedAttempt }, false)[0];
System.assertEquals(false, result.isSuccess(), 'INITIAL_GATE_BYPASS: Caller-supplied projections must not authorize Live.');
System.assertEquals(StatusCode.FIELD_CUSTOM_VALIDATION_EXCEPTION, result.getErrors()[0].getStatusCode(),
    'INITIAL_GATE_FAILURE_SOURCE: The deterministic go-live gate must reject the transition.');
System.debug(LoggingLevel.WARN, 'TrackingOps controlled initial gate failure verified; authoritative Fail remained binding.');
