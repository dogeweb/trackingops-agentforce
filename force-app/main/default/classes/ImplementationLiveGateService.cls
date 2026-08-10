/**
 * Integrity guard for the Live transition. This deliberately runs without sharing because a
 * before-trigger gate must inspect authoritative records even when the requesting user cannot
 * read every finding or Task; otherwise sharing/FLS could become a go-live bypass. It performs
 * no DML and only adds an error to the pending Implementation update.
 */
public without sharing class ImplementationLiveGateService {
    public static void enforce(List<Implementation__c> incoming, Map<Id, Implementation__c> priorById) {
        Set<Id> candidateIds = new Set<Id>();
        for (Implementation__c record : incoming) {
            if (record.Status__c == 'Live' && priorById.get(record.Id).Status__c != 'Live') candidateIds.add(record.Id);
        }
        if (candidateIds.isEmpty()) return;

        Map<Id, ImplementationLiveGateAssessment.Result> assessments = ImplementationLiveGateAssessment.assess(candidateIds);

        for (Implementation__c record : incoming) {
            if (!candidateIds.contains(record.Id)) continue;
            List<String> blockers = assessments.get(record.Id).blockers;
            if (!blockers.isEmpty()) record.Status__c.addError('Go-live is blocked by authoritative evidence: ' + String.join(blockers, '; ') + '.');
        }
    }
}
