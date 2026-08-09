/** Deterministic comparison of approved tracking requirements and normalized evidence. */
public inherited sharing class ValidationService {
    public class ValidationException extends Exception {}
    public class Evaluation {
        public Id implementationId; public Id assetId; public String executionId;
        public Datetime windowStart; public Datetime windowEnd; public Datetime completedAt; public Datetime evidenceAt;
        public String overallStatus; public Decimal readinessScore; public Integer criticalFindings; public Integer findingCount;
        public Decimal coveragePercent; public Decimal duplicateRate; public Decimal freshnessMinutes; public String telemetrySource;
        public String externalEvidenceIds; public String scopeFingerprint; public List<FindingDraft> findings = new List<FindingDraft>();
    }
    public class FindingDraft {
        public Id requirementId; public Id assetId; public String type; public String severity;
        public String evidence; public String businessImpact; public String suggestedAction; public Decimal confidence;
    }
    private class ScopedRequirement { Tracking_Requirement__c requirement; Id assetId; ScopedRequirement(Tracking_Requirement__c r, Id a) { requirement = r; assetId = a; } }

    public static List<Evaluation> evaluate(List<TrackingPlanValidator.ValidationRequest> requests, TelemetryEvidenceProvider provider) {
        if (requests == null || requests.isEmpty()) return new List<Evaluation>();
        Set<Id> implementationIds = new Set<Id>(); Set<Id> requestedAssetIds = new Set<Id>();
        for (TrackingPlanValidator.ValidationRequest request : requests) {
            if (request == null || request.implementationId == null) throw new ValidationException('INVALID_INPUT: Each validation request requires an implementationId.');
            implementationIds.add(request.implementationId); if (request.assetId != null) requestedAssetIds.add(request.assetId);
        }
        assertReadable();
        Map<Id, Asset> assetsById = new Map<Id, Asset>(); Map<Id, List<Asset>> assetsByImplementation = new Map<Id, List<Asset>>();
        for (Asset asset : (List<Asset>) Security.stripInaccessible(AccessType.READABLE, [SELECT Id, Implementation__c, Platform__c FROM Asset WHERE Implementation__c IN :implementationIds OR Id IN :requestedAssetIds WITH USER_MODE]).getRecords()) {
            assetsById.put(asset.Id, asset);
            if (asset.Implementation__c != null) {
                if (!assetsByImplementation.containsKey(asset.Implementation__c)) assetsByImplementation.put(asset.Implementation__c, new List<Asset>());
                assetsByImplementation.get(asset.Implementation__c).add(asset);
            }
        }
        for (TrackingPlanValidator.ValidationRequest request : requests) if (request.assetId != null && (!assetsById.containsKey(request.assetId) || assetsById.get(request.assetId).Implementation__c != request.implementationId))
            throw new ValidationException('ASSET_SCOPE_INVALID: The requested Asset does not belong to the selected Implementation.');
        Map<Id, List<Tracking_Requirement__c>> requirementsByImplementation = new Map<Id, List<Tracking_Requirement__c>>();
        for (Tracking_Requirement__c requirement : (List<Tracking_Requirement__c>) Security.stripInaccessible(AccessType.READABLE, [SELECT Id, Implementation__c, Asset__c, Event_Name__c, Property_Name__c, Expected_Data_Type__c, Required__c, Business_Importance__c, Platform__c FROM Tracking_Requirement__c WHERE Implementation__c IN :implementationIds AND Review_Status__c = 'Approved' WITH USER_MODE]).getRecords()) {
            if (!requirementsByImplementation.containsKey(requirement.Implementation__c)) requirementsByImplementation.put(requirement.Implementation__c, new List<Tracking_Requirement__c>());
            requirementsByImplementation.get(requirement.Implementation__c).add(requirement);
        }
        TrackingOps_Config__mdt config = TrackingOps_Config__mdt.getInstance('Default');
        if (config == null) throw new ValidationException('CONFIGURATION_UNAVAILABLE: TrackingOps_Config__mdt.Default is required.');
        List<TelemetryEvidence> supplied = provider.getEvidence(requests);
        Map<Id, List<TelemetryEvidence>> evidenceByImplementation = new Map<Id, List<TelemetryEvidence>>();
        for (TelemetryEvidence item : supplied == null ? new List<TelemetryEvidence>() : supplied) if (item != null && item.implementationId != null && implementationIds.contains(item.implementationId) && assetsById.containsKey(item.assetId) && assetsById.get(item.assetId).Implementation__c == item.implementationId) {
            if (!evidenceByImplementation.containsKey(item.implementationId)) evidenceByImplementation.put(item.implementationId, new List<TelemetryEvidence>());
            evidenceByImplementation.get(item.implementationId).add(item);
        }
        Map<Id, String> scopeFingerprints = TrackingScopeFingerprint.forImplementations(implementationIds);
        List<Evaluation> results = new List<Evaluation>();
        for (TrackingPlanValidator.ValidationRequest request : requests) results.add(evaluateOne(request, requirementsByImplementation.get(request.implementationId), assetsByImplementation.get(request.implementationId), evidenceByImplementation.get(request.implementationId), config, scopeFingerprints.get(request.implementationId)));
        return results;
    }

    private static Evaluation evaluateOne(TrackingPlanValidator.ValidationRequest request, List<Tracking_Requirement__c> requirements, List<Asset> assets, List<TelemetryEvidence> evidence, TrackingOps_Config__mdt config, String scopeFingerprint) {
        Evaluation result = new Evaluation(); result.implementationId = request.implementationId; result.assetId = request.assetId; result.executionId = String.isBlank(request.executionId) ? generatedExecutionId() : request.executionId; result.windowStart = request.windowStart; result.windowEnd = request.windowEnd; result.completedAt = System.now();
        requirements = requirements == null ? new List<Tracking_Requirement__c>() : requirements; assets = assets == null ? new List<Asset>() : assets; evidence = filterEvidence(evidence, request.assetId, request.windowStart, request.windowEnd);
        result.telemetrySource = sourceFor(evidence); result.evidenceAt = latestEvidenceAt(evidence); result.externalEvidenceIds = externalIds(evidence); result.scopeFingerprint = scopeFingerprint;
        ValidationEvidenceTimePolicy.Assessment timeAssessment = ValidationEvidenceTimePolicy.assess(request.windowStart, request.windowEnd, result.evidenceAt);
        if (!timeAssessment.valid) { addFinding(result, null, request.assetId, 'Insufficient Evidence', 'High', timeAssessment.code + ': ' + timeAssessment.message, 'Time-invalid telemetry cannot establish readiness.', 'Correct the evidence window or timestamp and revalidate.', 1); result.coveragePercent = 0; result.readinessScore = 0; result.duplicateRate = 0; result.freshnessMinutes = 0; result.findingCount = 1; result.criticalFindings = 0; result.overallStatus = 'Insufficient Evidence'; return result; }
        Integer requiredCount = 0; Integer satisfiedCount = 0; Decimal highestDuplicateRate = 0; Decimal oldestFreshness = 0;
        List<ScopedRequirement> scoped = scopeRequirements(requirements, assets, request.assetId);
        if (scoped.isEmpty()) addFinding(result, null, request.assetId, 'Insufficient Evidence', 'High', 'No approved tracking requirements apply to the requested implementation scope.', 'The approved tracking contract is unavailable for this scope.', 'Approve and scope the tracking plan before validation.', 1);
        for (ScopedRequirement scope : scoped) {
            Tracking_Requirement__c requirement = scope.requirement; if (!requirement.Required__c) continue; requiredCount++;
            List<TelemetryEvidence> eventEvidence = matchingEvidence(evidence, scope, false); List<TelemetryEvidence> propertyEvidence = matchingEvidence(evidence, scope, true);
            if (eventEvidence.isEmpty() || !hasMinimumCount(eventEvidence, config.Minimum_Observed_Count__c)) { addFinding(result, requirement.Id, scope.assetId, evidence.isEmpty() ? 'Insufficient Evidence' : 'Missing Event', severityFor(requirement), evidence.isEmpty() ? 'No normalized telemetry evidence was returned for approved requirement ' + requirement.Event_Name__c + '.' : 'No qualifying observation for event ' + requirement.Event_Name__c + '.', 'Telemetry absence cannot establish implementation readiness.', 'Restore or implement telemetry and revalidate.', 1); continue; }
            if (!String.isBlank(requirement.Property_Name__c) && (propertyEvidence.isEmpty() || !hasValidProperty(propertyEvidence, config.Minimum_Observed_Count__c))) { addFinding(result, requirement.Id, scope.assetId, 'Missing Property', severityFor(requirement), 'Event ' + requirement.Event_Name__c + ' lacks valid property ' + requirement.Property_Name__c + '.', 'A required purchase or journey property is unavailable.', 'Add the required property and revalidate.', 1); continue; }
            if (!String.isBlank(requirement.Property_Name__c) && !hasExpectedType(propertyEvidence, requirement.Expected_Data_Type__c)) { addFinding(result, requirement.Id, scope.assetId, 'Type Mismatch', severityFor(requirement), 'Observed type does not match expected ' + requirement.Expected_Data_Type__c + ' for ' + requirement.Property_Name__c + '.', 'Downstream analytics may interpret this property incorrectly.', 'Correct the property type and revalidate.', 1); continue; }
            Boolean blocked = false;
            for (TelemetryEvidence item : eventEvidence) { highestDuplicateRate = Math.max(highestDuplicateRate, safeDecimal(item.duplicateRate)); Decimal freshness = freshnessMinutes(item.lastSeenAt); oldestFreshness = Math.max(oldestFreshness, freshness); if (freshness > config.Validation_Freshness_Hours__c * 60) { addFinding(result, requirement.Id, scope.assetId, 'Stale Data', 'High', 'Last seen ' + String.valueOf(item.lastSeenAt) + ' exceeds the configured freshness window.', 'Evidence is too old to support a go-live decision.', 'Send current telemetry and revalidate.', 1); blocked = true; break; } if (safeDecimal(item.duplicateRate) >= config.Duplicate_Rate_Warning__c) { String severity = safeDecimal(item.duplicateRate) >= config.Duplicate_Rate_Critical__c ? 'Critical' : 'High'; addFinding(result, requirement.Id, scope.assetId, 'Duplicate Spike', severity, 'Observed duplicate rate ' + String.valueOf(item.duplicateRate) + '% for ' + requirement.Event_Name__c + '.', 'Duplicate events distort funnel and revenue reporting.', 'Investigate client retry and duplicate dispatch behavior.', 1); blocked = true; break; } }
            if (!blocked) satisfiedCount++;
        }
        result.coveragePercent = requiredCount == 0 ? 0 : (Decimal.valueOf(satisfiedCount) * 100) / requiredCount; result.readinessScore = result.coveragePercent.setScale(0); result.duplicateRate = highestDuplicateRate; result.freshnessMinutes = oldestFreshness; result.findingCount = result.findings.size(); result.criticalFindings = 0;
        Boolean insufficient = evidence.isEmpty(); Boolean blocking = false; for (FindingDraft finding : result.findings) { if (finding.severity == 'Critical') result.criticalFindings++; if (finding.type == 'Insufficient Evidence') insufficient = true; if (finding.severity == 'Critical' || finding.severity == 'High') blocking = true; }
        // A stale, missing, duplicate, or otherwise blocking requirement cannot retain
        // partial readiness from unrelated requirements. It is not go-live evidence.
        if (insufficient || blocking) result.readinessScore = 0;
        result.overallStatus = insufficient ? 'Insufficient Evidence' : (blocking ? 'Fail' : (result.findings.isEmpty() ? 'Pass' : 'Warning'));
        return result;
    }

    private static List<ScopedRequirement> scopeRequirements(List<Tracking_Requirement__c> requirements, List<Asset> assets, Id requestedAssetId) { List<ScopedRequirement> scoped = new List<ScopedRequirement>(); for (Tracking_Requirement__c requirement : requirements) for (Asset asset : assets) if ((requestedAssetId == null || asset.Id == requestedAssetId) && (requirement.Asset__c == null || requirement.Asset__c == asset.Id) && platformApplies(requirement.Platform__c, asset.Platform__c)) scoped.add(new ScopedRequirement(requirement, asset.Id)); return scoped; }
    private static Boolean platformApplies(String requirementPlatform, String assetPlatform) { return String.isBlank(requirementPlatform) || requirementPlatform == 'All' || requirementPlatform == assetPlatform; }
    private static List<TelemetryEvidence> filterEvidence(List<TelemetryEvidence> evidence, Id assetId, Datetime startAt, Datetime endAt) { List<TelemetryEvidence> results = new List<TelemetryEvidence>(); for (TelemetryEvidence item : evidence == null ? new List<TelemetryEvidence>() : evidence) if ((assetId == null || item.assetId == assetId) && item.lastSeenAt != null && item.lastSeenAt >= startAt && item.lastSeenAt <= endAt) results.add(item); return results; }
    private static List<TelemetryEvidence> matchingEvidence(List<TelemetryEvidence> evidence, ScopedRequirement scope, Boolean requireProperty) { List<TelemetryEvidence> matches = new List<TelemetryEvidence>(); for (TelemetryEvidence item : evidence) if (item.assetId == scope.assetId && item.eventName == scope.requirement.Event_Name__c && (!requireProperty || item.propertyName == scope.requirement.Property_Name__c)) matches.add(item); return matches; }
    private static Boolean hasMinimumCount(List<TelemetryEvidence> evidence, Decimal minimum) { for (TelemetryEvidence item : evidence) if (safeDecimal(item.observedCount) >= minimum) return true; return false; }
    private static Boolean hasValidProperty(List<TelemetryEvidence> evidence, Decimal minimum) { for (TelemetryEvidence item : evidence) if (safeDecimal(item.observedCount) >= minimum && safeDecimal(item.validPropertyRate) >= 100) return true; return false; }
    private static Boolean hasExpectedType(List<TelemetryEvidence> evidence, String expected) { for (TelemetryEvidence item : evidence) if (item.dataType != null && expected != null && item.dataType.toLowerCase() == expected.toLowerCase()) return true; return false; }
    private static Datetime latestEvidenceAt(List<TelemetryEvidence> evidence) { Datetime latest; for (TelemetryEvidence item : evidence) if (item.lastSeenAt != null && (latest == null || item.lastSeenAt > latest)) latest = item.lastSeenAt; return latest; }
    private static String externalIds(List<TelemetryEvidence> evidence) { Set<String> ids = new Set<String>(); for (TelemetryEvidence item : evidence) if (!String.isBlank(item.externalEvidenceId)) ids.add(item.externalEvidenceId); return String.join(new List<String>(ids), ';'); }
    private static String sourceFor(List<TelemetryEvidence> evidence) { if (evidence.isEmpty() || String.isBlank(evidence[0].sourceType)) return 'Unavailable'; return evidence[0].sourceType; }
    private static Decimal freshnessMinutes(Datetime lastSeenAt) { return lastSeenAt == null ? Decimal.valueOf(999999999) : (System.now().getTime() - lastSeenAt.getTime()) / 60000; }
    private static String generatedExecutionId() { String entropy = String.valueOf(System.now().getTime()) + ':' + String.valueOf(Crypto.getRandomInteger()); return EncodingUtil.convertToHex(Crypto.generateDigest('SHA-256', Blob.valueOf(entropy))); }
    private static Decimal safeDecimal(Decimal value) { return value == null ? 0 : value; }
    private static String severityFor(Tracking_Requirement__c requirement) { return requirement.Business_Importance__c == 'Critical' ? 'Critical' : 'High'; }
    private static void addFinding(Evaluation result, Id requirementId, Id assetId, String type, String severity, String evidence, String impact, String action, Decimal confidence) { FindingDraft draft = new FindingDraft(); draft.requirementId = requirementId; draft.assetId = assetId; draft.type = type; draft.severity = severity; draft.evidence = evidence; draft.businessImpact = impact; draft.suggestedAction = action; draft.confidence = confidence; result.findings.add(draft); }
    private static void assertReadable() { if (!Schema.sObjectType.Tracking_Requirement__c.isAccessible() || !Schema.sObjectType.Asset.isAccessible() || !Schema.sObjectType.Tracking_Requirement__c.fields.Platform__c.isAccessible() || !Schema.sObjectType.Asset.fields.Implementation__c.isAccessible() || !Schema.sObjectType.Asset.fields.Platform__c.isAccessible()) throw new ValidationException('ACCESS_DENIED: You cannot read the scoped tracking requirements and Assets.'); }
}
