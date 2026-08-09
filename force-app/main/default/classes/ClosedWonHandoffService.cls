/** Creates the governed onboarding record graph for a Closed Won Opportunity. */
public inherited sharing class ClosedWonHandoffService {
    public class Request { @InvocableVariable(required=true) public Id opportunityId; }
    public class Result {
        @InvocableVariable public Id opportunityId;
        @InvocableVariable public Id implementationId;
        @InvocableVariable public Boolean succeeded;
        @InvocableVariable public Boolean alreadyExists;
        @InvocableVariable public String errorCode;
        @InvocableVariable public String errorMessage;
    }
    private class HandoffException extends Exception {}
    private static final List<String> ONBOARDING_TASKS = new List<String>{
        'Sponsor Confirmation', 'Technical Discovery', 'Tracking Plan Import',
        'Telemetry Connection', 'Validation', 'Go-Live Review'
    };

    @InvocableMethod(label='Create Closed Won TrackingOps Handoff' description='Idempotently creates the TrackingOps onboarding work for Closed Won Opportunities.')
    public static List<Result> handoff(List<Request> requests) {
        List<Result> results = new List<Result>();
        if (requests == null || requests.isEmpty()) return results;
        Map<Id, Result> byOpportunity = new Map<Id, Result>();
        Set<Id> opportunityIds = new Set<Id>();
        for (Request request : requests) {
            Result result = new Result(); result.opportunityId = request == null ? null : request.opportunityId;
            results.add(result);
            if (request == null || request.opportunityId == null) {
                result.errorCode = 'INVALID_INPUT'; result.errorMessage = 'Each request requires an Opportunity ID.';
            } else if (byOpportunity.containsKey(request.opportunityId)) {
                result.errorCode = 'DUPLICATE_REQUEST'; result.errorMessage = 'The Opportunity appears more than once in this invocation.';
            } else { byOpportunity.put(request.opportunityId, result); opportunityIds.add(request.opportunityId); }
        }
        if (opportunityIds.isEmpty()) return results;
        Savepoint checkpoint = Database.setSavepoint();
        try {
            Map<Id, Opportunity> opportunities = new Map<Id, Opportunity>([
                SELECT Id, Name, AccountId, OwnerId, CloseDate, StageName, TrackingOps_Target_Go_Live__c, TrackingOps_Telemetry_Key__c
                FROM Opportunity WHERE Id IN :opportunityIds WITH USER_MODE
            ]);
            if (opportunities.size() != opportunityIds.size()) throw new HandoffException('OPPORTUNITY_NOT_FOUND: An Opportunity was unavailable to this user.');
            Map<Id, List<OpportunityLineItem>> linesByOpportunity = new Map<Id, List<OpportunityLineItem>>();
            List<OpportunityLineItem> scopedLines = (List<OpportunityLineItem>) Security.stripInaccessible(AccessType.READABLE, [
                SELECT OpportunityId, PricebookEntry.Product2Id, PricebookEntry.Product2.TrackingOps_Platform__c
                FROM OpportunityLineItem WHERE OpportunityId IN :opportunityIds
            ]).getRecords();
            for (OpportunityLineItem line : scopedLines) {
                if (!linesByOpportunity.containsKey(line.OpportunityId)) linesByOpportunity.put(line.OpportunityId, new List<OpportunityLineItem>());
                linesByOpportunity.get(line.OpportunityId).add(line);
            }
            // Verify the caller can execute the governed handoff before evaluating scope.
            // A recognized-scope result therefore cannot bypass a missing permission failure.
            assertAccess();
            // Preserve a business-actionable scope result before any downstream access or DML error can mask it.
            List<Opportunity> scopedOpportunities = new List<Opportunity>();
            for (Opportunity opportunity : opportunities.values()) {
                Result result = byOpportunity.get(opportunity.Id);
                if (opportunity.StageName != 'Closed Won') {
                    result.succeeded = false;
                    result.errorCode = 'OPPORTUNITY_NOT_CLOSED_WON';
                    result.errorMessage = 'Handoff is allowed only for Closed Won Opportunities.';
                    continue;
                }
                Scope scope = scopeFor(linesByOpportunity.get(opportunity.Id));
                if (!scope.web && !scope.mobile) {
                    result.succeeded = false;
                    result.errorCode = 'RECOGNIZED_SCOPE_REQUIRED';
                    result.errorMessage = 'At least one Opportunity Product must have TrackingOps Platform set to Web or Mobile.';
                    continue;
                }
                scopedOpportunities.add(opportunity);
            }
            if (scopedOpportunities.isEmpty()) return results;
            Map<String, Implementation__c> existing = new Map<String, Implementation__c>();
            Set<String> sourceKeys = keysFor(opportunityIds);
            for (Implementation__c record : [SELECT Id, Source_Opportunity_Key__c, Telemetry_Key__c FROM Implementation__c WHERE Source_Opportunity_Key__c IN :sourceKeys WITH USER_MODE]) existing.put(record.Source_Opportunity_Key__c, record);
            List<Implementation__c> inserts = new List<Implementation__c>();
            List<Opportunity> candidates = new List<Opportunity>();
            for (Opportunity opportunity : scopedOpportunities) {
                Result result = byOpportunity.get(opportunity.Id);
                Scope scope = scopeFor(linesByOpportunity.get(opportunity.Id));
                String key = String.valueOf(opportunity.Id);
                if (existing.containsKey(key)) {
                    result.implementationId = existing.get(key).Id; result.succeeded = true; result.alreadyExists = true; candidates.add(opportunity);
                } else {
                    inserts.add(new Implementation__c(Name = 'TrackingOps - ' + opportunity.Name, Account__c = opportunity.AccountId,
                        Opportunity__c = opportunity.Id, Source_Opportunity_Key__c = key, Telemetry_Key__c = implementationTelemetryKey(opportunity), Status__c = 'Discovery', Health__c = 'On Track',
                          Target_Go_Live__c = opportunity.TrackingOps_Target_Go_Live__c,
                        // Stakeholder role assignment begins in Discovery; Closed Won retains commercial context without guessing Contact roles.
                        // Private Implementation sharing grants the intended delivery owner access. Keep the
                        // business lookup and record owner aligned; the lookup alone does not grant access.
                        Implementation_Consultant__c = opportunity.OwnerId, OwnerId = opportunity.OwnerId));
                    candidates.add(opportunity);
                }
            }
            // Telemetry keys are server-derived integration identifiers. The caller has already
            // proven read access to the source Opportunity; direct FLS never grants key writes.
            if (!inserts.isEmpty()) Database.insert(inserts, true, AccessLevel.SYSTEM_MODE);
            Map<Id, Id> implementationByOpportunity = new Map<Id, Id>();
            for (Opportunity opportunity : candidates) if (existing.containsKey(String.valueOf(opportunity.Id))) implementationByOpportunity.put(opportunity.Id, existing.get(String.valueOf(opportunity.Id)).Id);
            for (Implementation__c record : inserts) implementationByOpportunity.put(Id.valueOf(record.Source_Opportunity_Key__c), record.Id);
            Set<String> assetKeys = new Set<String>(); Set<String> taskKeys = new Set<String>();
            for (Opportunity opportunity : candidates) { for (String platform : new List<String>{'Web','iOS','Android'}) assetKeys.add(String.valueOf(opportunity.Id) + ':' + platform); for (String subject : ONBOARDING_TASKS) taskKeys.add(String.valueOf(opportunity.Id) + ':onboarding:' + subject); }
            Set<String> existingAssetKeys = new Set<String>(); for (Asset record : [SELECT TrackingOps_Key__c FROM Asset WHERE TrackingOps_Key__c IN :assetKeys WITH USER_MODE]) existingAssetKeys.add(record.TrackingOps_Key__c);
            Set<String> existingTaskKeys = new Set<String>(); for (Task record : [SELECT TrackingOps_Task_Key__c FROM Task WHERE TrackingOps_Task_Key__c IN :taskKeys WITH USER_MODE]) existingTaskKeys.add(record.TrackingOps_Task_Key__c);
            List<Implementation__c> existingKeyUpdates = new List<Implementation__c>();
            List<Asset> assets = new List<Asset>(); List<Task> tasks = new List<Task>();
            for (Opportunity opportunity : candidates) {
                Id implementationId = implementationByOpportunity.get(opportunity.Id);
                Scope scope = scopeFor(linesByOpportunity.get(opportunity.Id));
                Implementation__c existingImplementation = existing.get(String.valueOf(opportunity.Id));
                if (existingImplementation != null && String.isBlank(existingImplementation.Telemetry_Key__c)) {
                    existingKeyUpdates.add(new Implementation__c(Id = implementationId, Telemetry_Key__c = implementationTelemetryKey(opportunity)));
                }
                addAssets(assets, existingAssetKeys, opportunity, implementationId, scope);
                for (String subject : ONBOARDING_TASKS) if (!existingTaskKeys.contains(String.valueOf(opportunity.Id) + ':onboarding:' + subject)) tasks.add(new Task(Subject = subject, Status = 'Not Started', Priority = 'Normal',
                    ActivityDate = Date.today(), WhatId = implementationId, OwnerId = opportunity.OwnerId, Implementation__c = implementationId,
                    TrackingOps_Task_Key__c = String.valueOf(opportunity.Id) + ':onboarding:' + subject));
                Result result = byOpportunity.get(opportunity.Id); result.implementationId = implementationId; result.succeeded = true;
            }
            if (!existingKeyUpdates.isEmpty()) Database.update(existingKeyUpdates, true, AccessLevel.SYSTEM_MODE);
            if (!assets.isEmpty()) Database.insert(assets, true, AccessLevel.SYSTEM_MODE);
            // TrackingOps task relationship/idempotency fields are server-owned so a user cannot
            // forge onboarding completion or remediation linkage. This list is constructed only
            // from the Closed Won scope above.
            if (!tasks.isEmpty()) Database.insert(tasks, true, AccessLevel.SYSTEM_MODE);
        } catch (Exception error) {
            Database.rollback(checkpoint);
            for (Result result : results) if (result.errorCode == null) {
                result.succeeded = false; result.alreadyExists = false; result.implementationId = null;
                result.errorCode = code(error, 'HANDOFF_FAILED'); result.errorMessage = error.getMessage();
            }
        }
        return results;
    }
    private class Scope { Boolean web = false; Boolean mobile = false; Id webProductId; Id mobileProductId; }
    private static Scope scopeFor(List<OpportunityLineItem> lines) {
        Scope scope = new Scope();
        if (lines == null) return scope;
        for (OpportunityLineItem line : lines) {
            if (line.PricebookEntry.Product2.TrackingOps_Platform__c == 'Web') { scope.web = true; scope.webProductId = line.PricebookEntry.Product2Id; }
            if (line.PricebookEntry.Product2.TrackingOps_Platform__c == 'Mobile') { scope.mobile = true; scope.mobileProductId = line.PricebookEntry.Product2Id; }
        }
        return scope;
    }
    private static void addAssets(List<Asset> assets, Set<String> existingKeys, Opportunity opportunity, Id implementationId, Scope scope) {
        if (scope.web && !existingKeys.contains(String.valueOf(opportunity.Id) + ':Web')) assets.add(assetFor('Production Web', 'Web', opportunity, implementationId, scope.webProductId));
        if (scope.mobile) {
            if (!existingKeys.contains(String.valueOf(opportunity.Id) + ':iOS')) assets.add(assetFor('Production iOS', 'iOS', opportunity, implementationId, scope.mobileProductId));
            if (!existingKeys.contains(String.valueOf(opportunity.Id) + ':Android')) assets.add(assetFor('Production Android', 'Android', opportunity, implementationId, scope.mobileProductId));
        }
    }
    private static Asset assetFor(String suffix, String platform, Opportunity opportunity, Id implementationId, Id productId) {
        return new Asset(Name = opportunity.Name + ' - ' + suffix, AccountId = opportunity.AccountId, Product2Id = productId,
            Implementation__c = implementationId, Platform__c = platform, TrackingOps_Key__c = String.valueOf(opportunity.Id) + ':' + platform,
            Telemetry_Key__c = assetTelemetryKey(opportunity, platform));
    }
    private static String implementationTelemetryKey(Opportunity opportunity) { return telemetryStem(opportunity) + '-IMPLEMENTATION'; }
    private static String assetTelemetryKey(Opportunity opportunity, String platform) {
        String suffix = platform == 'Web' ? 'WEB-PROD' : (platform == 'iOS' ? 'IOS-PROD' : 'ANDROID-PROD');
        return telemetryStem(opportunity) + '-' + suffix;
    }
    private static String telemetryStem(Opportunity opportunity) {
        if (!String.isBlank(opportunity.TrackingOps_Telemetry_Key__c)) return opportunity.TrackingOps_Telemetry_Key__c.trim();
        // Legacy/test opportunities can still hand off deterministically without exposing a Salesforce ID in an integration key.
        return 'TRACKINGOPS-' + EncodingUtil.convertToHex(Crypto.generateDigest('SHA-256', Blob.valueOf(String.valueOf(opportunity.Id)))).substring(0, 16);
    }
    private static Set<String> keysFor(Set<Id> ids) { Set<String> keys = new Set<String>(); for (Id idValue : ids) keys.add(String.valueOf(idValue)); return keys; }
    private static void assertAccess() {
        if (!Schema.sObjectType.Opportunity.isAccessible() || !Schema.sObjectType.Opportunity.fields.TrackingOps_Telemetry_Key__c.isAccessible() || !Schema.sObjectType.Implementation__c.isCreateable() ||
            !Schema.sObjectType.Asset.isCreateable() || !Schema.sObjectType.Task.isCreateable()) throw new HandoffException('ACCESS_DENIED: Required TrackingOps handoff access is missing.');
    }
    private static String code(Exception error, String fallback) { Integer divider = error.getMessage() == null ? -1 : error.getMessage().indexOf(':'); return divider > 0 ? error.getMessage().substring(0, divider) : fallback; }
}
