/** Server-owned approval state machine. Callers supply only record IDs, nonce, version, and an explicit decision. */
public inherited sharing class RemediationApprovalService {
    public class PendingRequest { @InvocableVariable(required=true) public Id implementationId; @InvocableVariable(required=true) public Id findingId; @InvocableVariable public Id proposedOwnerId; }
    public class DecisionRequest { @InvocableVariable(required=true) public Id recommendationId; @InvocableVariable(required=true) public String decision; @InvocableVariable(required=true) public String approvalNonce; @InvocableVariable(required=true) public Decimal recommendationVersion; }
    public class Result { @InvocableVariable public Id recommendationId; @InvocableVariable public Id caseId; @InvocableVariable public Id taskId; @InvocableVariable public String outcome; @InvocableVariable public String errorCode; @InvocableVariable public String errorMessage; @InvocableVariable public String approvalNonce; @InvocableVariable public Decimal recommendationVersion; }
    private class ApprovalException extends Exception {}

    /** Creates (or returns) a server snapshot in Draft then Pending Approval; the caller cannot set audit/action fields. */
    public static List<Result> createPending(List<PendingRequest> requests) {
        List<Result> results = resultsFor(requests == null ? 0 : requests.size());
        if (requests == null || requests.isEmpty()) return results;
        try { assertPermission(); } catch (Exception e) { failAll(results, e); return results; }
        Set<Id> findingIds = new Set<Id>(); for (PendingRequest r : requests) if (r != null && r.findingId != null) findingIds.add(r.findingId);
        Map<Id, Validation_Finding__c> findings = findingsById(findingIds, false);
        Map<Id, Agent_Recommendation__c> pendingByFinding = new Map<Id, Agent_Recommendation__c>();
        for (Agent_Recommendation__c item : [SELECT Id, Validation_Finding__c, Approval_Nonce__c, Recommendation_Version__c FROM Agent_Recommendation__c WHERE Validation_Finding__c IN :findingIds AND Decision__c = 'Pending Approval' AND Execution_Status__c = 'Not Started' WITH USER_MODE]) pendingByFinding.put(item.Validation_Finding__c, item);
        List<Agent_Recommendation__c> inserts = new List<Agent_Recommendation__c>(); List<Integer> insertIndexes = new List<Integer>();
        for (Integer i = 0; i < requests.size(); i++) {
            PendingRequest request = requests[i]; Result out = results[i];
            try {
                if (request == null || request.implementationId == null || request.findingId == null) throw new ApprovalException('INVALID_INPUT: Implementation and finding are required.');
                Validation_Finding__c finding = findings.get(request.findingId); assertEligible(request.implementationId, finding);
                if (pendingByFinding.containsKey(finding.Id)) { populatePending(out, pendingByFinding.get(finding.Id)); continue; }
                Agent_Recommendation__c recommendation = new Agent_Recommendation__c(
                    Name='Pending remediation - ' + finding.Id, Implementation__c=request.implementationId,
                    Validation_Finding__c=finding.Id, Validation_Run__c=finding.Validation_Run__c, Asset__c=finding.Asset__c,
                    Proposed_Action__c=finding.Suggested_Action__c, Action_Snapshot__c=finding.Suggested_Action__c,
                    Proposed_Owner__c=request.proposedOwnerId, Requires_Approval__c=true, Decision__c='Draft',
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
                if (saved[j].isSuccess()) { inserts[j].Id = saved[j].getId(); populatePending(out, inserts[j]); }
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
                assertCurrentEvidence(recommendation, finding, latestRuns.get(recommendation.Implementation__c));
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
        Map<String, Case> casesByKey = new Map<String, Case>(); Map<String, Task> tasksByKey = new Map<String, Task>();
        Set<String> caseKeys = new Set<String>(); Set<String> taskKeys = new Set<String>();
        for (Agent_Recommendation__c r : recommendations) { caseKeys.add(r.Execution_Key__c + ':case'); taskKeys.add(r.Execution_Key__c + ':task'); }
        for (Case c : [SELECT Id, TrackingOps_Remediation_Key__c FROM Case WHERE TrackingOps_Remediation_Key__c IN :caseKeys WITH USER_MODE]) casesByKey.put(c.TrackingOps_Remediation_Key__c, c);
        for (Task t : [SELECT Id, TrackingOps_Task_Key__c FROM Task WHERE TrackingOps_Task_Key__c IN :taskKeys WITH USER_MODE]) tasksByKey.put(t.TrackingOps_Task_Key__c, t);
        Map<Id, Implementation__c> implementations = new Map<Id, Implementation__c>((List<Implementation__c>) Security.stripInaccessible(AccessType.READABLE, [SELECT Id, Account__c FROM Implementation__c WHERE Id IN :new Map<Id, Agent_Recommendation__c>(recommendations).keySet() WITH USER_MODE]).getRecords());
        Id queue = queueId(); Id recordType = recordTypeId(); List<SObject> work = new List<SObject>();
        for (Agent_Recommendation__c r : recommendations) {
            Validation_Finding__c f = findings.get(r.Validation_Finding__c); String caseKey = r.Execution_Key__c + ':case'; String taskKey = r.Execution_Key__c + ':task';
            if (!casesByKey.containsKey(caseKey)) work.add(new Case(RecordTypeId=recordType, OwnerId=queue, AccountId=implementations.get(r.Implementation__c).Account__c, Subject='TrackingOps blocker: ' + r.Execution_Key__c, Status='New', Origin='Web', Implementation__c=r.Implementation__c, Validation_Finding__c=f.Id, Agent_Recommendation__c=r.Id, TrackingOps_Remediation_Key__c=caseKey));
            if (!tasksByKey.containsKey(taskKey)) work.add(new Task(Subject='Remediate tracking blocker', Status='Not Started', Priority='High', ActivityDate=Date.today().addDays(5), WhatId=r.Implementation__c, OwnerId=r.Proposed_Owner__c == null ? UserInfo.getUserId() : r.Proposed_Owner__c, Implementation__c=r.Implementation__c, Validation_Finding__c=f.Id, Agent_Recommendation__c=r.Id, TrackingOps_Task_Key__c=taskKey));
        }
            if (!work.isEmpty()) { Database.SaveResult[] saved = Database.insert(work, true, AccessLevel.USER_MODE); for (Database.SaveResult ignored : saved) {} }
            List<Implementation__c> updates = new List<Implementation__c>(); for (Agent_Recommendation__c r : recommendations) updates.add(new Implementation__c(Id=r.Implementation__c, Health__c='Blocked'));
            if (!updates.isEmpty()) Database.update(updates, true, AccessLevel.USER_MODE);
            for (Case c : [SELECT Id, TrackingOps_Remediation_Key__c FROM Case WHERE TrackingOps_Remediation_Key__c IN :caseKeys WITH USER_MODE]) casesByKey.put(c.TrackingOps_Remediation_Key__c, c);
            for (Task t : [SELECT Id, TrackingOps_Task_Key__c FROM Task WHERE TrackingOps_Task_Key__c IN :taskKeys WITH USER_MODE]) tasksByKey.put(t.TrackingOps_Task_Key__c, t);
            for (Agent_Recommendation__c r : recommendations) { r.Execution_Status__c='Succeeded'; r.Case__c=casesByKey.get(r.Execution_Key__c + ':case').Id; r.Task__c=tasksByKey.get(r.Execution_Key__c + ':task').Id; }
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
    private static Map<Id, Agent_Recommendation__c> recommendationsById(Set<Id> ids) { return new Map<Id, Agent_Recommendation__c>((List<Agent_Recommendation__c>) Security.stripInaccessible(AccessType.READABLE, [SELECT Id, Implementation__c, Validation_Finding__c, Validation_Run__c, Asset__c, Proposed_Action__c, Proposed_Owner__c, Approval_Nonce__c, Recommendation_Version__c, Evidence_Hash__c, Decision__c, Execution_Status__c, Execution_Key__c, Case__c, Task__c FROM Agent_Recommendation__c WHERE Id IN :ids WITH USER_MODE FOR UPDATE]).getRecords()); }
    private static Map<Id, Validation_Finding__c> findingsById(Set<Id> ids, Boolean lockRows) { return new Map<Id, Validation_Finding__c>((List<Validation_Finding__c>) Security.stripInaccessible(AccessType.READABLE, [SELECT Id, Implementation__c, Asset__c, Status__c, Evidence__c, Suggested_Action__c, Validation_Run__c, Validation_Run__r.Completed_At__c FROM Validation_Finding__c WHERE Id IN :ids WITH USER_MODE]).getRecords()); }
    private static Map<Id, Validation_Run__c> latestRuns(Iterable<Agent_Recommendation__c> recommendations) { Set<Id> ids=new Set<Id>(); for(Agent_Recommendation__c r:recommendations) ids.add(r.Implementation__c); Map<Id,Validation_Run__c> out=new Map<Id,Validation_Run__c>(); for(Validation_Run__c run:[SELECT Id,Implementation__c,Completed_At__c FROM Validation_Run__c WHERE Implementation__c IN :ids WITH USER_MODE ORDER BY Completed_At__c DESC NULLS LAST, CreatedDate DESC]) if(!out.containsKey(run.Implementation__c)) out.put(run.Implementation__c,run); return out; }
    private static void assertEligible(Id implementationId, Validation_Finding__c finding) { if(finding==null || finding.Implementation__c!=implementationId) throw new ApprovalException('RELATIONSHIP_INVALID: Finding does not belong to the implementation.'); if(finding.Status__c!='Open') throw new ApprovalException('FINDING_NOT_OPEN: Only an open finding can be remediated.'); }
    private static void assertPending(DecisionRequest request, Agent_Recommendation__c r) { if(r.Decision__c!='Pending Approval'||r.Execution_Status__c!='Not Started'||r.Approval_Nonce__c!=request.approvalNonce||r.Recommendation_Version__c!=request.recommendationVersion) throw new ApprovalException('APPROVAL_STATE_INVALID: Refresh the server-created recommendation before deciding.'); }
    private static void assertCurrentEvidence(Agent_Recommendation__c r, Validation_Finding__c f, Validation_Run__c latest) { if(latest==null||latest.Id!=r.Validation_Run__c||f.Validation_Run__c!=r.Validation_Run__c) throw new ApprovalException('LATEST_RUN_REQUIRED: The recommendation no longer references the latest validation run.'); if(r.Evidence_Hash__c!=evidenceHash(f,r.Proposed_Action__c,Integer.valueOf(String.valueOf(r.Recommendation_Version__c)))) throw new ApprovalException('EVIDENCE_HASH_MISMATCH: Finding evidence changed; create a new recommendation.'); TrackingOps_Config__mdt c=TrackingOps_Config__mdt.getInstance('Default'); if(c==null||latest.Completed_At__c==null||latest.Completed_At__c.addHours(Integer.valueOf(c.Validation_Freshness_Hours__c))<System.now()) throw new ApprovalException('EVIDENCE_STALE: Validation evidence is stale.'); }
    private static void assertPermission() { if(!FeatureManagement.checkPermission('Approve_TrackingOps_Remediation')||!Schema.sObjectType.Agent_Recommendation__c.isAccessible()||!Schema.sObjectType.Validation_Finding__c.isAccessible()) throw new ApprovalException('REMEDIATION_PERMISSION_REQUIRED: Governed remediation approval permission and evidence access are required.'); }
    private static void assertExecutionAccess() { if(!Schema.sObjectType.Case.isCreateable()||!Schema.sObjectType.Task.isCreateable()||!Schema.sObjectType.Implementation__c.isUpdateable()||!Schema.sObjectType.Implementation__c.fields.Health__c.isUpdateable()) throw new ApprovalException('ACCESS_DENIED: Case, Task, or implementation remediation access is missing.'); }
    private static Id queueId(){ List<Group> q=[SELECT Id FROM Group WHERE Type='Queue' AND DeveloperName='TrackingOps_Blockers' WITH USER_MODE LIMIT 1]; if(q.isEmpty()) throw new ApprovalException('QUEUE_MANUAL_SETUP_REQUIRED: TrackingOps Blockers queue must be configured.'); return q[0].Id; }
    private static Id recordTypeId(){ Schema.RecordTypeInfo info=Schema.SObjectType.Case.getRecordTypeInfosByDeveloperName().get('Implementation_Blocker'); if(info==null) throw new ApprovalException('CASE_RECORD_TYPE_REQUIRED: Implementation Blocker record type must be configured.'); return info.getRecordTypeId(); }
    private static void populatePending(Result out,Agent_Recommendation__c r){out.recommendationId=r.Id;out.approvalNonce=r.Approval_Nonce__c;out.recommendationVersion=r.Recommendation_Version__c;out.outcome='Pending Approval';}
    private static void populateSucceeded(Result out,Agent_Recommendation__c r){out.recommendationId=r.Id;out.caseId=r.Case__c;out.taskId=r.Task__c;out.outcome='Succeeded';}
    private static List<Result> resultsFor(Integer size){List<Result> out=new List<Result>();for(Integer i=0;i<size;i++)out.add(new Result());return out;}
    private static String nonce(){return EncodingUtil.convertToHex(Crypto.generateDigest('SHA-256',Blob.valueOf(String.valueOf(System.now().getTime())+Crypto.getRandomInteger())));}
    private static String evidenceHash(Validation_Finding__c f,String action,Integer version){return EncodingUtil.convertToHex(Crypto.generateDigest('SHA-256',Blob.valueOf(f.Id+'|'+f.Validation_Run__c+'|'+f.Evidence__c+'|'+action+'|'+version)));}
    private static String idempotencyKey(Id findingId,String action,Integer version){return EncodingUtil.convertToHex(Crypto.generateDigest('SHA-256',Blob.valueOf(findingId+'|'+action+'|'+version)));}
    private static void failAll(List<Result> results,Exception e){for(Result r:results)fail(r,e);}
    private static void fail(Result r,Exception e){r.outcome='Failed';r.errorCode=code(e,'APPROVAL_EXECUTION_FAILED');r.errorMessage=e.getMessage();}
    private static String code(Exception e,String fallback){String m=e.getMessage();Integer p=m==null?-1:m.indexOf(':');return p>0?m.substring(0,p):fallback;}
}
