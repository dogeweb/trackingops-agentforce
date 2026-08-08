/** Core Fallback provider. Synthetic aggregate telemetry only; it is never Data 360 evidence. */
public inherited sharing class CoreTelemetryProvider implements TelemetryEvidenceProvider {
    public List<TelemetryEvidence> getEvidence(List<TrackingPlanValidator.ValidationRequest> requests) {
        Telemetry_Provider_Config__mdt config = Telemetry_Provider_Config__mdt.getInstance('Active');
        if (config == null || config.Provider__c != 'CoreFallback') {
            throw new TelemetryEvidenceProviderFactory.ProviderUnavailableException('CORE_FALLBACK_NOT_ACTIVE: The synthetic Core Fallback provider is not the active provider.');
        }
        if (!Schema.sObjectType.Observed_Telemetry__c.isAccessible()) {
            throw new TelemetryEvidenceProviderFactory.ProviderUnavailableException('ACCESS_DENIED: Core Fallback telemetry is not readable.');
        }
        Set<Id> implementationIds = new Set<Id>(); Datetime earliest; Datetime latest;
        for (TrackingPlanValidator.ValidationRequest request : requests) {
            if (request == null || request.implementationId == null || request.windowStart == null || request.windowEnd == null) continue;
            implementationIds.add(request.implementationId);
            if (earliest == null || request.windowStart < earliest) earliest = request.windowStart;
            if (latest == null || request.windowEnd > latest) latest = request.windowEnd;
        }
        List<TelemetryEvidence> results = new List<TelemetryEvidence>();
        if (implementationIds.isEmpty() || earliest == null || latest == null) return results;
        List<Observed_Telemetry__c> scoped = (List<Observed_Telemetry__c>) Security.stripInaccessible(AccessType.READABLE, [SELECT Implementation__c, Asset__c, Event_Name__c, Property_Name__c, Observed_Count__c, Last_Seen_At__c, Duplicate_Rate__c, Valid_Property_Rate__c, Data_Type__c, Provider__c, Provenance__c, Evidence_Hash__c, External_Evidence_Id__c FROM Observed_Telemetry__c WHERE Implementation__c IN :implementationIds AND Last_Seen_At__c >= :earliest AND Last_Seen_At__c <= :latest WITH USER_MODE]).getRecords();
        for (Observed_Telemetry__c source : scoped) {
            if (source.Provider__c != 'CoreFallback' || String.isBlank(source.Provenance__c) ||
                String.isBlank(source.Evidence_Hash__c) || source.Evidence_Hash__c != evidenceHash(source)) continue;
            if (!matchesRequestScope(source, requests)) continue;
            TelemetryEvidence item = new TelemetryEvidence(); item.implementationId = source.Implementation__c; item.assetId = source.Asset__c;
            item.eventName = source.Event_Name__c; item.propertyName = source.Property_Name__c; item.observedCount = source.Observed_Count__c;
            item.lastSeenAt = source.Last_Seen_At__c; item.duplicateRate = source.Duplicate_Rate__c; item.validPropertyRate = source.Valid_Property_Rate__c;
            item.dataType = source.Data_Type__c; item.sourceType = 'Core Fallback'; item.externalEvidenceId = source.External_Evidence_Id__c;
            results.add(item);
        }
        return results;
    }

    /** Stable integrity value for synthetic fallback fixtures; never represents Data 360 provenance. */
    @TestVisible static String evidenceHash(Observed_Telemetry__c source) {
        String material = String.join(new List<String>{
            String.valueOf(source.Implementation__c), String.valueOf(source.Asset__c), source.Event_Name__c,
            source.Property_Name__c, source.Data_Type__c, String.valueOf(source.Observed_Count__c),
            String.valueOf(source.Last_Seen_At__c), String.valueOf(source.Duplicate_Rate__c),
            String.valueOf(source.Valid_Property_Rate__c), source.Provider__c, source.Provenance__c,
            source.External_Evidence_Id__c
        }, '|');
        return EncodingUtil.convertToHex(Crypto.generateDigest('SHA-256', Blob.valueOf(material)));
    }

    private static Boolean matchesRequestScope(Observed_Telemetry__c source, List<TrackingPlanValidator.ValidationRequest> requests) {
        for (TrackingPlanValidator.ValidationRequest request : requests) {
            if (request != null && request.implementationId == source.Implementation__c &&
                (request.assetId == null || request.assetId == source.Asset__c) &&
                source.Last_Seen_At__c >= request.windowStart && source.Last_Seen_At__c <= request.windowEnd) return true;
        }
        return false;
    }
}
