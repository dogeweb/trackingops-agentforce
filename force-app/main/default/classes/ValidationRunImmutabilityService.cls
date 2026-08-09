/**
 * Evidence records are append-only. This intentionally runs without sharing in a before trigger:
 * immutability is an integrity control, not a record-visibility decision. No service has a
 * legitimate post-insert update path for these business/evidence fields; lifecycle work writes
 * findings and Implementation projections instead.
 */
public without sharing class ValidationRunImmutabilityService {
    public static void enforce(List<Validation_Run__c> incoming, Map<Id, Validation_Run__c> priorById) {
        for (Validation_Run__c record : incoming) {
            Validation_Run__c prior = priorById.get(record.Id);
            if (changed(record, prior)) record.addError('Validation Runs are immutable after insert. Create a new validation execution instead of changing stored evidence or status.');
        }
    }
    private static Boolean changed(Validation_Run__c current, Validation_Run__c prior) {
        return current.Name != prior.Name || current.Implementation__c != prior.Implementation__c || current.Asset__c != prior.Asset__c
            || current.Execution_Id__c != prior.Execution_Id__c || current.Started_At__c != prior.Started_At__c
            || current.Completed_At__c != prior.Completed_At__c || current.Window_Start__c != prior.Window_Start__c
            || current.Window_End__c != prior.Window_End__c || current.Coverage_Percent__c != prior.Coverage_Percent__c
            || current.Duplicate_Rate__c != prior.Duplicate_Rate__c || current.Freshness_Minutes__c != prior.Freshness_Minutes__c
            || current.Overall_Status__c != prior.Overall_Status__c || current.Telemetry_Source__c != prior.Telemetry_Source__c
            || current.Evidence_At__c != prior.Evidence_At__c || current.External_Evidence_Ids__c != prior.External_Evidence_Ids__c
            || current.Scope_Fingerprint__c != prior.Scope_Fingerprint__c;
    }
}
