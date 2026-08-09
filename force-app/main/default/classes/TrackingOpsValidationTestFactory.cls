@IsTest
public class TrackingOpsValidationTestFactory {
    private static Integer implementationSequence = 0;

    public static Implementation__c implementationRecord() {
        implementationSequence++;
        Account account = new Account(Name = 'Synthetic validation account ' + implementationSequence);
        insertTestOnly(new List<SObject>{account});
        Opportunity opportunity = new Opportunity(
            Name = 'Synthetic validation opportunity ' + implementationSequence,
            AccountId = account.Id,
            StageName = 'Prospecting',
            CloseDate = Date.today().addDays(30)
        );
        insertTestOnly(new List<SObject>{opportunity});
        Implementation__c record = new Implementation__c(
            Name = 'Synthetic implementation',
            Account__c = account.Id,
            Opportunity__c = opportunity.Id,
            Source_Opportunity_Key__c = 'test-' + implementationSequence
        );
        insertTestOnly(new List<SObject>{record});
        return record;
    }
    public static Asset assetRecord(Id implementationId) {
        Implementation__c implementation = [SELECT Account__c FROM Implementation__c WHERE Id = :implementationId LIMIT 1];
        Asset record = new Asset(Name = 'Synthetic web property', AccountId = implementation.Account__c,
            Implementation__c = implementationId, Platform__c = 'Web');
        insertTestOnly(new List<SObject>{record});
        return record;
    }
    public static Tracking_Requirement__c requirement(Id implementationId, Id assetId, String eventName, String propertyName, String expectedType, String importance) {
        Tracking_Requirement__c record = new Tracking_Requirement__c(
            Name = eventName + ':' + String.valueOf(propertyName), Implementation__c = implementationId, Asset__c = assetId,
            Event_Name__c = eventName, Property_Name__c = propertyName, Expected_Data_Type__c = expectedType,
            Required__c = true, Business_Importance__c = importance, Review_Status__c = 'Approved'
        );
        insertTestOnly(new List<SObject>{record});
        return record;
    }
    public static TelemetryEvidence evidence(Id implementationId, Id assetId, String eventName, String propertyName, String dataType) {
        TelemetryEvidence item = new TelemetryEvidence(); item.implementationId = implementationId; item.assetId = assetId;
        item.eventName = eventName; item.propertyName = propertyName; item.dataType = dataType; item.observedCount = 10;
        item.validPropertyRate = 100; item.duplicateRate = 0; item.lastSeenAt = System.now();
        item.sourceType = 'Test Only'; item.externalEvidenceId = 'synthetic-' + eventName + '-' + String.valueOf(propertyName);
        return item;
    }
    public static TrackingPlanValidator.ValidationRequest request(Id implementationId, Boolean persist, String executionId) {
        TrackingPlanValidator.ValidationRequest request = new TrackingPlanValidator.ValidationRequest();
        request.implementationId = implementationId; request.persistResults = persist; request.executionId = executionId;
        request.windowStart = System.now().addHours(-1); request.windowEnd = System.now(); return request;
    }
    /** Test data deliberately bypasses the validation org's incomplete package FLS. Production services do not use this helper. */
    public static void insertTestOnly(List<SObject> records) {
        Database.insert(records, true, AccessLevel.SYSTEM_MODE);
    }
    public class FakeProvider implements TelemetryEvidenceProvider {
        private List<TelemetryEvidence> records;
        public FakeProvider(List<TelemetryEvidence> records) { this.records = records; }
        public List<TelemetryEvidence> getEvidence(List<TrackingPlanValidator.ValidationRequest> requests) { return records; }
    }
}
