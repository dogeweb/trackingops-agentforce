/** Server-owned approval state machine. Callers supply only record IDs, nonce, version, and an explicit decision. */
public inherited sharing class RemediationApprovalService {
    public class PendingRequest { @InvocableVariable(required=true) public Id implementationId; @InvocableVariable(required=true) public Id findingId; }
    public class DecisionRequest { @InvocableVariable(required=true) public Id recommendationId; @InvocableVariable(required=true) public String decision; @InvocableVariable(required=true) public String approvalNonce; @InvocableVariable(required=true) public Decimal recommendationVersion; }
    public class Result {
        @InvocableVariable public Id recommendationId; @InvocableVariable public Id caseId; @InvocableVariable public Id taskId;
        @InvocableVariable public String outcome; @InvocableVariable public String errorCode; @InvocableVariable public String errorMessage;
        @InvocableVariable public String approvalNonce; @InvocableVariable public Decimal recommendationVersion;
        @InvocableVariable public String findingEvidence; @InvocableVariable public String businessImpact;
        @InvocableVariable public String telemetrySource; @InvocableVariable public Datetime evidenceTimestamp;
        @InvocableVariable public Id assetId; @InvocableVariable public String assetName; @InvocableVariable public String platform;
        @InvocableVariable public String proposedAction; @InvocableVariable public Id proposedOwnerId; @InvocableVariable public String proposedOwnerName;
        @InvocableVariable public String recordsToCreate;
    }
    private class ApprovalException extends Exception {}

    /** Creates (or returns) a server snapshot in Draft then Pending Approval; the caller cannot set audit/action fields. */
    public static List<Result> createPending(List<PendingRequest> requests) {
        List<Result> results = resultsFor(requests == null ? 0 : requests.size());
        if (requests == null || requests.isEmpty()) return results;
        try { assertPermission(); } catch (Exception e) { failAll(results, e); return results; }
        Set<Id> findingIds = new Set<Id>(); for (PendingRequest r : requests) if (r != null && r.findingId != null) findingIds.add(r.findingId);
        Map<Id, Validation_Finding__c> findings = findingsById(findingIds, false);
        Set<Id> implementationIds = new Set<Id>(); for (Validation_Finding__c finding : findings.values()) implementationIds.add(finding.Implementation__c);
        Map<Id, Implementation__c> implementations = implementationContexts(implementationIds);
        Map<Id, Agent_Recommendation__c> pendingByFinding = new Map<Id, Agent_Recommendation__c>();
        for (Agent_Recommendation__c item : [SELECT Id, Validation_Finding__c, Proposed_Action__c, Proposed_Owner__c, Proposed_Owner__r.Name, Approval_Nonce__c, Recommendation_Version__c FROM Agent_Recommendation__c WHERE Validation_Finding__c IN :findingIds AND Decision__c = 'Pending Approval' AND Execution_Status__c = 'Not Started' WITH USER_MODE]) pendingByFinding.put(item.Validation_Finding__c, item);
        List<Agent_Recommendation__c> inserts = new List<Agent_Recommendation__c>(); List<Integer> insertIndexes = new List<Integer>();
        for (Integer i = 0; i < requests.size(); i++) {
            PendingRequest request = requests[i]; Result out = results[i];
            try {
                if (request == null || request.implementationId == null || request.findingId == null) throw new ApprovalException('INVALID_INPUT: Implementation and finding are required.');
                Validation_Finding__c finding = findings.get(request.findingId); assertEligible(request.implementationId, finding);
                Implementation__c implementation = implementations.get(request.implementationId);
                if (implementation == null) throw new ApprovalException('IMPLEMENTATION_NOT_FOUND: The implementation is unavailable to this user.');
                if (pendingByFinding.containsKey(finding.Id)) { populatePending(out, pendingByFinding.get(finding.Id), finding, implementation); continue; }
                Agent_Recommendation__c recommendation = new Agent_Recommendation__c(
                    Name='Pending remediation - ' + finding.Id, Implementation__c=request.implementationId,
                    Validation_Finding__c=finding.Id, Validation_Run__c=finding.Validation_Run__c, Asset__c=finding.Asset__c,
                    Proposed_Action__c=finding.Suggested_Action__c, Action_Snapshot__c=finding.Suggested_Action__c,
                    Proposed_Owner__c=implementation.Implementation_Consultant__c == null ? UserInfo.getUserId() : implementation.Implementation_Consultant__c, Requires_Approval__c=true, Decision__c='Draft',
                    Execution_Status__c='Not Started', Evidence_Snapshot__c=finding.Evidence__c,
                    Approval_Nonce__c=nonce(), Recommendation_Version__c=1
                );
                recommendation.Evidence_Hash__c = evidenceHash(finding, recommendation.Proposed_Action__c, 1);
                // The only permitted transition into the persisted record is server-owned Draft -> Pending Approval.
                recommendation.Decision__c = 'Pending Approval'; inserts.add(recommendation); insertIndexes.add(i);
            } catch (Exception e) { fail(out, e); }
        }
        if (!inserts.isEmpty()) {
            Database.SaveResult[] saved = Database.insert(inserts, false, AccessLevel.SYSTEM_MODE);
            for (Integer j = 0; j < saved.size(); j++) {
                Result out = results[insertIndexes[j]];
                if (saved[j].isSuccess()) { inserts[j].Id = saved[j].getId(); Agent_Recommendation__c recommendation = inserts[j]; Validation_Finding__c finding = findings.get(recommendation.Validation_Finding__c); populatePending(out, recommendation, finding, implementations.get(recommendation.Implementation__c)); }
                else fail(out, new ApprovalException('PENDING_CREATE_FAILED: ' + saved[j].getErrors()[0].getMessage()));
            }
        }
        return results;
    }

    @InvocableMethod(label='Decide And Execute TrackingOps Remediation' description='Records an explicit decision then executes only a matching server-created recommendation.')
    public static List<Result> decideAndExecute(List<DecisionRequest> requests) {
        List<Result> results = resultsFor(requests == null ? 0 : requests.size());
        if (requests == null || requests.isEmpty()) return results;
        try { assertPermission(); assertExecutionAccess(); } catch (Exception e) { failAll(results, e); return results; }
        Set<Id> ids = new Set<Id>(); for (DecisionRequest r : requests) if (r != null && r.recommendationId != null) ids.add(r.recommendationId);
        Map<Id, Agent_Recommendation__c> recommendations = recommendationsById(ids);
        Set<Id> findingIds = new Set<Id>(); for (Agent_Recommendation__c r : recommendations.values()) findingIds.add(r.Validation_Finding__c);
        Map<Id, Validation_Finding__c> findings = findingsById(findingIds, true);
        Map<Id, Validation_Run__c> latestRuns = latestRuns(recommendations.values());
        Set<Id> implementationIds = new Set<Id>(); for (Agent_Recommendation__c recommendation : recommendations.values()) implementationIds.add(recommendation.Implementation__c);
        Map<Id, String> currentFingerprints = TrackingScopeFingerprint.forImplementations(implementationIds);
        List<Agent_Recommendation__c> rejects = new List<Agent_Recommendation__c>();
        List<Agent_Recommendation__c> executable = new List<Agent_Recommendation__c>();
        Map<Id, Integer> resultIndexByRecommendation = new Map<Id, Integer>();
        for (Integer i = 0; i < requests.size(); i++) {
            DecisionRequest request = requests[i]; Result out = results[i];
            try {
                if (request == null || request.recommendationId == null || (request.decision != 'Approve' && request.decision != 'Reject')) throw new ApprovalException('INVALID_DECISION: Decision must be Approve or Reject.');
                Agent_Recommendation__c recommendation = recommendations.get(request.recommendationId);
                if (recommendation == null) throw new ApprovalException('RECOMMENDATION_NOT_FOUND: The recommendation is unavailable to this user.');
                if (recommendation.Execution_Status__c == 'Succeeded') { populateSucceeded(out, recommendation); continue; }
                assertPending(request, recommendation);
                Validation_Finding__c finding = findings.get(recommendation.Validation_Finding__c); assertEligible(recommendation.Implementation__c, finding);
                assertCurrentEvidence(recommendation, finding, latestRuns.get(recommendation.Implementation__c), currentFingerprints);
                recommendation.Decided_By__c = UserInfo.getUserId(); recommendation.Decided_At__c = System.now();
                recommendation.Recommendation_Version__c++;
                if (request.decision == 'Reject') { recommendation.Decision__c = 'Rejected'; rejects.add(recommendation); resultIndexByRecommendation.put(recommendation.Id, i); }
                else { recommendation.Decision__c = 'Approved'; recommendation.Execution_Status__c = 'Executing'; recommendation.Execution_Key__c = idempotencyKey(finding.Id, recommendation.Proposed_Action__c, Integer.valueOf(String.valueOf(recommendation.Recommendation_Version__c))); executable.add(recommendation); resultIndexByRecommendation.put(recommendation.Id, i); }
            } catch (Exception e) { fail(out, e); }
        }
        persistRejects(rejects, results, resultIndexByRecommendation);
        executeApproved(executable, findings, results, resultIndexByRecommendation);
        return results;
    }

    private static void executeApproved(List<Agent_Recommendation__c> recommendations, Map<Id, Validation_Finding__c> findings, List<Result> results, Map<Id, Integer> indexes) {
        if (recommendations.isEmpty()) return;
        Savepoint checkpoint = Database.setSavepoint();
        try {
        Map<String, Id> caseIdsByKey = new Map<String, Id>(); Map<String, Id> taskIdsByKey = new Map<String, Id>();
        Set<String> caseKeys = new Set<String>(); Set<String> taskKeys = new Set<String>();
        for (Agent_Recommendation__c r : recommendations) { caseKeys.add(r.Execution_Key__c + ':case'); taskKeys.add(r.Execution_Key__c + ':task'); }
        for (Case c : [SELECT Id, TrackingOps_Remediation_Key__c FROM Case WHERE TrackingOps_Remediation_Key__c IN :caseKeys WITH USER_MODE]) caseIdsByKey.put(c.TrackingOps_Remediation_Key__c, c.Id);
        for (Task t : [SELECT Id, TrackingOps_Task_Key__c FROM Task WHERE TrackingOps_Task_Key__c IN :taskKeys WITH USER_MODE]) taskIdsByKey.put(t.TrackingOps_Task_Key__c, t.Id);
        Set<Id> implementationIds = new Set<Id>();
        for (Agent_Recommendation__c recommendation : recommendations) implementationIds.add(recommendation.Implementation__c);
        Map<Id, Implementation__c> implementations = new Map<Id, Implementation__c>((List<Implementation__c>) Security.stripInaccessible(AccessType.READABLE, [SELECT Id, Account__c, Technical_Owner__c FROM Implementation__c WHERE Id IN :implementationIds WITH USER_MODE]).getRecords());
        Id queue = queueId(); Id recordType = recordTypeId(); List<SObject> work = new List<SObject>();
        for (Agent_Recommendation__c r : recommendations) {
            Validation_Finding__c f = findings.get(r.Validation_Finding__c); String caseKey = r.Execution_Key__c + ':case'; String taskKey = r.Execution_Key__c + ':task';
            if (!caseIdsByKey.containsKey(caseKey)) {
                Implementation__c implementation = implementations.get(r.Implementation__c);
                if (implementation == null) throw new ApprovalException('IMPLEMENTATION_NOT_FOUND: The implementation is unavailable to this user.');
                Case blockerCase = new Case(OwnerId=queue, AccountId=implementation.Account__c, ContactId=implementation.Technical_Owner__c, AssetId=f.Asset__c, Subject='TrackingOps blocker: ' + r.Execution_Key__c, Status='New', Origin='Web', Implementation__c=r.Implementation__c, Validation_Finding__c=f.Id, Agent_Recommendation__c=r.Id, TrackingOps_Remediation_Key__c=caseKey);
                blockerCase.put('RecordTypeId', recordType);
                work.add(blockerCase);
            }
            if (!taskIdsByKey.containsKey(taskKey)) work.add(new Task(Subject='Remediate tracking blocker', Status='Not Started', Priority='High', ActivityDate=Date.today().addDays(5), WhatId=r.Implementation__c, OwnerId=r.Proposed_Owner__c == null ? UserInfo.getUserId() : r.Proposed_Owner__c, Implementation__c=r.Implementation__c, Validation_Finding__c=f.Id, Agent_Recommendation__c=r.Id, TrackingOps_Task_Key__c=taskKey));
        }
            if (!work.isEmpty()) {
                Database.SaveResult[] saved = Database.insert(work, true, AccessLevel.SYSTEM_MODE);
                for (Integer index = 0; index < saved.size(); index++) {
                    SObject inserted = work[index];
                    if (inserted instanceof Case) caseIdsByKey.put(((Case) inserted).TrackingOps_Remediation_Key__c, saved[index].getId());
                    else if (inserted instanceof Task) taskIdsByKey.put(((Task) inserted).TrackingOps_Task_Key__c, saved[index].getId());
                }
            }
            List<Implementation__c> updates = new List<Implementation__c>(); for (Agent_Recommendation__c r : recommendations) updates.add(new Implementation__c(Id=r.Implementation__c, Health__c='Blocked'));
            if (!updates.isEmpty()) Database.update(updates, true, AccessLevel.SYSTEM_MODE);
            for (Agent_Recommendation__c r : recommendations) {
                Id caseId = caseIdsByKey.get(r.Execution_Key__c + ':case'); Id taskId = taskIdsByKey.get(r.Execution_Key__c + ':task');
                if (caseId == null || taskId == null) throw new ApprovalException('WORK_ID_UNAVAILABLE: The atomic remediation transaction did not return all work IDs.');
                r.Execution_Status__c='Succeeded'; r.Case__c=caseId; r.Created_Task_Id__c=String.valueOf(taskId);
            }
            Database.update(recommendations, true, AccessLevel.SYSTEM_MODE);
            for (Agent_Recommendation__c r : recommendations) populateSucceeded(results[indexes.get(r.Id)], r);
        } catch (Exception e) {
            Database.rollback(checkpoint);
            for (Agent_Recommendation__c r : recommendations) { r.Execution_Status__c='Failed'; r.Failure_Code__c=code(e, 'APPROVAL_EXECUTION_FAILED'); r.Failure_Message__c=e.getMessage(); }
            Database.update(recommendations, false, AccessLevel.SYSTEM_MODE);
            for (Agent_Recommendation__c r : recommendations) fail(results[indexes.get(r.Id)], e);
        }
    }

    private static void persistRejects(List<Agent_Recommendation__c> rejects, List<Result> results, Map<Id, Integer> indexes) { if (!rejects.isEmpty()) { Database.SaveResult[] saved=Database.update(rejects, false, AccessLevel.SYSTEM_MODE); for(Integer i=0;i<saved.size();i++) if(saved[i].isSuccess()){ Result r=results[indexes.get(rejects[i].Id)]; r.recommendationId=rejects[i].Id; r.outcome='Rejected'; } else fail(results[indexes.get(rejects[i].Id)],new ApprovalException('REJECTION_AUDIT_FAILED: '+saved[i].getErrors()[0].getMessage())); } }
    private static Map<Id, Agent_Recommendation__c> recommendationsById(Set<Id> ids) { return new Map<Id, Agent_Recommendation__c>((List<Agent_Recommendation__c>) Security.stripInaccessible(AccessType.READABLE, [SELECT Id, Implementation__c, Validation_Finding__c, Validation_Run__c, Asset__c, Proposed_Action__c, Proposed_Owner__c, Approval_Nonce__c, Recommendation_Version__c, Evidence_Hash__c, Decision__c, Execution_Status__c, Execution_Key__c, Case__c, Created_Task_Id__c FROM Agent_Recommendation__c WHERE Id IN :ids WITH USER_MODE FOR UPDATE]).getRecords()); }
    private static Map<Id, Validation_Finding__c> findingsById(Set<Id> ids, Boolean lockRows) { return new Map<Id, Validation_Finding__c>((List<Validation_Finding__c>) Security.stripInaccessible(AccessType.READABLE, [SELECT Id, Implementation__c, Asset__c, Asset__r.Name, Asset__r.Platform__c, Status__c, Evidence__c, Business_Impact__c, Suggested_Action__c, Validation_Run__c, Validation_Run__r.Evidence_At__c, Validation_Run__r.Telemetry_Source__c FROM Validation_Finding__c WHERE Id IN :ids WITH USER_MODE]).getRecords()); }
    private static Map<Id, Implementation__c> implementationContexts(Set<Id> ids) { return new Map<Id, Implementation__c>((List<Implementation__c>) Security.stripInaccessible(AccessType.READABLE, [SELECT Id, Implementation_Consultant__c, Implementation_Consultant__r.Name FROM Implementation__c WHERE Id IN :ids WITH USER_MODE]).getRecords()); }
    private static Map<Id, Validation_Run__c> latestRuns(Iterable<Agent_Recommendation__c> recommendations) { Set<Id> ids=new Set<Id>(); for(Agent_Recommendation__c r:recommendations) ids.add(r.Implementation__c); Map<Id,Validation_Run__c> out=new Map<Id,Validation_Run__c>(); for(Validation_Run__c run:[SELECT Id,Implementation__c,Evidence_At__c,Completed_At__c,Window_Start__c,Window_End__c,Scope_Fingerprint__c FROM Validation_Run__c WHERE Implementation__c IN :ids WITH USER_MODE ORDER BY Completed_At__c DESC NULLS LAST, CreatedDate DESC]) if(!out.containsKey(run.Implementation__c)) out.put(run.Implementation__c,run); return out; }
    private static void assertEligible(Id implementationId, Validation_Finding__c finding) { if(finding==null || finding.Implementation__c!=implementationId) throw new ApprovalException('RELATIONSHIP_INVALID: Finding does not belong to the implementation.'); if(finding.Status__c!='Open') throw new ApprovalException('FINDING_NOT_OPEN: Only an open finding can be remediated.'); }
    private static void assertPending(DecisionRequest request, Agent_Recommendation__c r) { if(r.Decision__c!='Pending Approval'||r.Execution_Status__c!='Not Started'||r.Approval_Nonce__c!=request.approvalNonce||r.Recommendation_Version__c!=request.recommendationVersion) throw new ApprovalException('APPROVAL_STATE_INVALID: Refresh the server-created recommendation before deciding.'); }
    private static void assertCurrentEvidence(Agent_Recommendation__c r, Validation_Finding__c f, Validation_Run__c latest, Map<Id, String> currentFingerprints) { if(latest==null||latest.Id!=r.Validation_Run__c||f.Validation_Run__c!=r.Validation_Run__c) throw new ApprovalException('LATEST_RUN_REQUIRED: The recommendation no longer references the latest validation run.'); if(!TrackingScopeFingerprint.isWellFormed(latest.Scope_Fingerprint__c)||latest.Scope_Fingerprint__c!=currentFingerprints.get(r.Implementation__c)) throw new ApprovalException('SCOPE_REVALIDATION_REQUIRED: The validated scope changed; revalidate before remediation.'); if(r.Evidence_Hash__c!=evidenceHash(f,r.Proposed_Action__c,Integer.valueOf(String.valueOf(r.Recommendation_Version__c)))) throw new ApprovalException('EVIDENCE_HASH_MISMATCH: Finding evidence changed; create a new recommendation.'); ValidationEvidenceTimePolicy.Assessment timeAssessment=ValidationEvidenceTimePolicy.assess(latest.Window_Start__c,latest.Window_End__c,latest.Evidence_At__c); if(!timeAssessment.valid) throw new ApprovalException(timeAssessment.code+': '+timeAssessment.message); }
    private static void assertPermission() { if(!FeatureManagement.checkPermission('Approve_TrackingOps_Remediation')||!Schema.sObjectType.Agent_Recommendation__c.isAccessible()||!Schema.sObjectType.Validation_Finding__c.isAccessible()) throw new ApprovalException('REMEDIATION_PERMISSION_REQUIRED: Governed remediation approval permission and evidence access are required.'); }
    private static void assertExecutionAccess() { if(!Schema.sObjectType.Case.isCreateable()||!Schema.sObjectType.Task.isCreateable()||!Schema.sObjectType.Implementation__c.isUpdateable()||!Schema.sObjectType.Implementation__c.fields.Health__c.isUpdateable()) throw new ApprovalException('ACCESS_DENIED: Case, Task, or implementation remediation access is missing.'); }
    private static Id queueId(){ List<Group> q=[SELECT Id FROM Group WHERE Type='Queue' AND DeveloperName='TrackingOps_Remediation' WITH USER_MODE LIMIT 1]; if(q.isEmpty()) throw new ApprovalException('QUEUE_MANUAL_SETUP_REQUIRED: TrackingOps Remediation queue must be configured.'); return q[0].Id; }
    private static Id recordTypeId(){ Schema.RecordTypeInfo info=Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName().get('Implementation_Blocker'); if(info==null) throw new ApprovalException('CASE_RECORD_TYPE_REQUIRED: Implementation Blocker record type must be configured.'); return info.getRecordTypeId(); }
    private static void populatePending(Result out,Agent_Recommendation__c r,Validation_Finding__c finding,Implementation__c implementation){
        out.recommendationId=r.Id; out.approvalNonce=r.Approval_Nonce__c; out.recommendationVersion=r.Recommendation_Version__c; out.outcome='Pending Approval';
        out.findingEvidence=finding.Evidence__c; out.businessImpact=finding.Business_Impact__c; out.telemetrySource=finding.Validation_Run__r.Telemetry_Source__c;
        out.evidenceTimestamp=finding.Validation_Run__r.Evidence_At__c; out.assetId=finding.Asset__c; out.assetName=finding.Asset__r == null ? null : finding.Asset__r.Name;
        out.platform=finding.Asset__r == null ? null : finding.Asset__r.Platform__c; out.proposedAction=r.Proposed_Action__c; out.proposedOwnerId=r.Proposed_Owner__c;
        out.proposedOwnerName=r.Proposed_Owner__r == null ? 'Current user' : r.Proposed_Owner__r.Name;
        out.recordsToCreate='One Implementation Blocker Case routed to TrackingOps_Remediation and one remediation Task. Entitlement is a manual setup boundary and will not be created.';
    }
    private static void populateSucceeded(Result out,Agent_Recommendation__c r){out.recommendationId=r.Id;out.caseId=r.Case__c;out.taskId=String.isBlank(r.Created_Task_Id__c)?null:Id.valueOf(r.Created_Task_Id__c);out.outcome='Succeeded';}
    private static List<Result> resultsFor(Integer size){List<Result> out=new List<Result>();for(Integer i=0;i<size;i++)out.add(new Result());return out;}
    private static String nonce(){return EncodingUtil.convertToHex(Crypto.generateDigest('SHA-256',Blob.valueOf(String.valueOf(System.now().getTime())+Crypto.getRandomInteger())));}
    private static String evidenceHash(Validation_Finding__c f,String action,Integer version){return EncodingUtil.convertToHex(Crypto.generateDigest('SHA-256',Blob.valueOf(f.Id+'|'+f.Validation_Run__c+'|'+f.Evidence__c+'|'+action+'|'+version)));}
    private static String idempotencyKey(Id findingId,String action,Integer version){return EncodingUtil.convertToHex(Crypto.generateDigest('SHA-256',Blob.valueOf(findingId+'|'+action+'|'+version)));}
    private static void failAll(List<Result> results,Exception e){for(Result r:results)fail(r,e);}
    private static void fail(Result r,Exception e){r.outcome='Failed';r.errorCode=code(e,'APPROVAL_EXECUTION_FAILED');r.errorMessage=e.getMessage();}
    private static String code(Exception e,String fallback){String m=e.getMessage();Integer p=m==null?-1:m.indexOf(':');return p>0?m.substring(0,p):fallback;}
}
