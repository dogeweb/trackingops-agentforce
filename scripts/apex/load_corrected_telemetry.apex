/* Idempotently loads a complete corrected synthetic LumenCasa batch, then persists a distinct revalidation. */
String initialPrefix = 'TRACKINGOPS-LUMENCASA-INITIAL-V1';
String correctedExecutionId = 'TRACKINGOPS-LUMENCASA-CORRECTED-V1-VALIDATION';
List<Implementation__c> implementations = [SELECT Id, Status__c FROM Implementation__c WHERE Opportunity__r.Name = 'LumenCasa Digital Analytics Rollout FY27' AND Account__r.Name = 'LumenCasa Italia S.p.A. (Synthetic)' LIMIT 2];
System.assertEquals(1, implementations.size(), 'CORRECTED_TELEMETRY_AMBIGUOUS_IMPLEMENTATION: Run reset before the demo.');
Implementation__c implementation = implementations[0];
System.assertNotEquals('Live', implementation.Status__c, 'CORRECTED_TELEMETRY_STAGE_INVALID: The fixture is already Live. Run reset before a new corrected-validation demo.');
Map<String, Observed_Telemetry__c> telemetryByExternalId = new Map<String, Observed_Telemetry__c>();
Set<String> correctedEvidenceIds = new Set<String>{
    initialPrefix + '-WEB-PAGE',
    initialPrefix + '-WEB-PRODUCT',
    initialPrefix + '-WEB-CART',
    initialPrefix + '-WEB-CHECKOUT',
    initialPrefix + '-WEB-PURCHASE',
    initialPrefix + '-IOS-PURCHASE',
    initialPrefix + '-ANDROID-PURCHASE'
};
for (Observed_Telemetry__c observation : [SELECT Id, Implementation__c, Asset__c, Event_Name__c, Property_Name__c, Data_Type__c, Observed_Count__c, Last_Seen_At__c, Duplicate_Rate__c, Valid_Property_Rate__c, Provider__c, Provenance__c, External_Evidence_Id__c FROM Observed_Telemetry__c WHERE External_Evidence_Id__c IN :correctedEvidenceIds]) telemetryByExternalId.put(observation.External_Evidence_Id__c, observation);
if (telemetryByExternalId.size() != 7) System.assert(false, 'CORRECTED_TELEMETRY_MISSING: Run seed.apex first.');
Datetime observedAt = System.now().addMinutes(-5);
Observed_Telemetry__c checkout = telemetryByExternalId.get(initialPrefix + '-WEB-CHECKOUT');
checkout.Duplicate_Rate__c = 0;
Observed_Telemetry__c androidPurchase = telemetryByExternalId.get(initialPrefix + '-ANDROID-PURCHASE');
androidPurchase.Valid_Property_Rate__c = 100;
for (Observed_Telemetry__c observation : telemetryByExternalId.values()) {
    observation.Last_Seen_At__c = observedAt;
    observation.Provenance__c = 'TrackingOps synthetic LumenCasa corrected fixture';
    observation.Evidence_Hash__c = CoreTelemetryProvider.evidenceHash(observation);
}
update telemetryByExternalId.values();
TrackingPlanValidator.ValidationRequest request = new TrackingPlanValidator.ValidationRequest();
request.implementationId = implementation.Id; request.executionId = correctedExecutionId; request.persistResults = true; request.windowStart = System.now().addHours(-1); request.windowEnd = System.now();
TrackingPlanValidator.ValidationResponse response = TrackingPlanValidator.validate(new List<TrackingPlanValidator.ValidationRequest>{request})[0];
System.debug(LoggingLevel.WARN, 'Corrected validation result: status=' + response.overallStatus + ', findings=' + response.findingCount + ', critical=' + response.criticalFindings + ', score=' + response.readinessScore + ', ready=' + response.ready + ', error=' + response.errorMessage);
if (response.overallStatus != 'Pass' || response.findingCount != 0 || !response.ready) System.assert(false, 'CORRECTED_VALIDATION_FAILED: Expected a persisted Pass without findings. ' + response.errorMessage);
System.debug(LoggingLevel.WARN, 'TrackingOps corrected synthetic telemetry loaded. Validation run=' + response.validationRunId + '. Core Fallback only.');
