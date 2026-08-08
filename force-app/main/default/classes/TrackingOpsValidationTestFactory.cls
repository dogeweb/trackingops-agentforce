@IsTest
private class TrackingOpsValidationTestFactory {
    private static Integer implementationSequence = 0;

    static Implementation__c implementationRecord() {
        implementationSequence++;
        Account account = new Account(Name = 'Synthetic validation account ' + implementationSequence);
        insert account;
        Opportunity opportunity = new Opportunity(
            Name = 'Synthetic validation opportunity ' + implementationSequence,
            AccountId = account.Id,
            StageName = 'Prospecting',
            CloseDate = Date.today().addDays(30)
        );
        insert opportunity;
        Implementation__c record = new Implementation__c(
            Name = 'Synthetic implementation',
            Account__c = account.Id,
            Opportunity__c = opportunity.Id,
            Source_Opportunity_Key__c = 'test-' + Test.getRunId() + '-' + implementationSequence
        );
        insert record;
        return record;
    }
    static Asset assetRecord(Id implementationId) {
        Asset record = new Asset(Name = 'Synthetic web property', Implementation__c = implementationId, Platform__c = 'Web');
        insert record;
        return record;
    }
    static Tracking_Requirement__c requirement(Id implementationId, Id assetId, String eventName, String propertyName, String expectedType, String importance) {
        Tracking_Requirement__c record = new Tracking_Requirement__c(
            Name = eventName + ':' + String.valueOf(propertyName), Implementation__c = implementationId, Asset__c = assetId,
            Event_Name__c = eventName, Property_Name__c = propertyName, Expected_Data_Type__c = expectedType,
            Required__c = true, Business_Importance__c = importance, Review_Status__c = 'Approved'
        );
        insert record;
        return record;
    }
    static TelemetryEvidence evidence(Id implementationId, Id assetId, String eventName, String propertyName, String dataType) {
        TelemetryEvidence item = new TelemetryEvidence(); item.implementationId = implementationId; item.assetId = assetId;
        item.eventName = eventName; item.propertyName = propertyName; item.dataType = dataType; item.observedCount = 10;
        item.validPropertyRate = 100; item.duplicateRate = 0; item.lastSeenAt = System.now();
        item.sourceType = 'Test Only'; item.externalEvidenceId = 'synthetic-' + eventName + '-' + String.valueOf(propertyName);
        return item;
    }
    static TrackingPlanValidator.ValidationRequest request(Id implementationId, Boolean persist, String executionId) {
        TrackingPlanValidator.ValidationRequest request = new TrackingPlanValidator.ValidationRequest();
        request.implementationId = implementationId; request.persistResults = persist; request.executionId = executionId;
        request.windowStart = System.now().addHours(-1); request.windowEnd = System.now(); return request;
    }
    class FakeProvider implements TelemetryEvidenceProvider {
        private List<TelemetryEvidence> records;
        FakeProvider(List<TelemetryEvidence> records) { this.records = records; }
        public List<TelemetryEvidence> getEvidence(List<TrackingPlanValidator.ValidationRequest> requests) { return records; }
    }
}
