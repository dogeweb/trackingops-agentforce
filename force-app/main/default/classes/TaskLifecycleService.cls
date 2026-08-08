/** Reconciles only the revalidation-work signal. This service never changes an Implementation to Live. */
public inherited sharing class TaskLifecycleService {
    public class Request { @InvocableVariable(required=true) public Id implementationId; }
    public class Result { @InvocableVariable public Id implementationId; @InvocableVariable public Boolean readyForRevalidation; @InvocableVariable public String errorCode; }
    @InvocableMethod(label='Reconcile TrackingOps Revalidation Readiness')
    public static List<Result> reconcile(List<Request> requests) {
        List<Result> results=new List<Result>(); if(requests==null) return results; Set<Id> ids=new Set<Id>(); for(Request r:requests) if(r!=null && r.implementationId!=null) ids.add(r.implementationId);
        Map<Id,Integer> incomplete=new Map<Id,Integer>();
        for(Task taskRecord:[SELECT Id, Implementation__c FROM Task WHERE Implementation__c IN :ids AND Status != 'Completed' WITH USER_MODE]) {
            Integer remaining=incomplete.containsKey(taskRecord.Implementation__c)?incomplete.get(taskRecord.Implementation__c):0;
            incomplete.put(taskRecord.Implementation__c,remaining+1);
        }
        List<Implementation__c> updates=new List<Implementation__c>(); for(Id idValue:ids) updates.add(new Implementation__c(Id=idValue,Ready_For_Revalidation__c=!incomplete.containsKey(idValue)));
        if(!updates.isEmpty() && Schema.sObjectType.Implementation__c.isUpdateable() && Schema.sObjectType.Implementation__c.fields.Ready_For_Revalidation__c.isUpdateable()) Database.update(updates,false,AccessLevel.USER_MODE);
        for(Request r:requests){ Result out=new Result(); out.implementationId=r==null?null:r.implementationId; out.readyForRevalidation=out.implementationId!=null&&!incomplete.containsKey(out.implementationId); results.add(out); } return results;
    }
}
