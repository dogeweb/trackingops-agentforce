/** Reconciles automation-owned task completion signals. This service never changes an Implementation to Live. */
public inherited sharing class TaskLifecycleService {
    public class Request { @InvocableVariable(required=true) public Id implementationId; }
    public class Result { @InvocableVariable public Id implementationId; @InvocableVariable public Boolean readyForRevalidation; @InvocableVariable public String errorCode; }
    @InvocableMethod(label='Reconcile TrackingOps Revalidation Readiness')
    public static List<Result> reconcile(List<Request> requests) {
        List<Result> results = initializeResults(requests);
        if (requests == null || requests.isEmpty()) return results;

        Set<Id> implementationIds = new Set<Id>();
        for (Request request : requests) if (request != null && request.implementationId != null) implementationIds.add(request.implementationId);
        if (implementationIds.isEmpty()) {
            failInvalidRequests(results);
            return results;
        }

        try {
            assertAccess();
            Map<Id, Implementation__c> authorizedImplementations = new Map<Id, Implementation__c>([
                SELECT Id FROM Implementation__c WHERE Id IN :implementationIds WITH USER_MODE
            ]);
            if (authorizedImplementations.size() != implementationIds.size()) {
                throw new TaskLifecycleException('IMPLEMENTATION_SCOPE_INVALID');
            }
            Set<Id> incompleteImplementationIds = new Set<Id>();
            Set<Id> onboardingImplementationIds = new Set<Id>();
            Set<Id> incompleteOnboardingImplementationIds = new Set<Id>();
            Set<Id> authorizedKeyedTaskIds = new Set<Id>();
            for (Task taskRecord : [
                SELECT Id, Implementation__c, Status, TrackingOps_Task_Key__c
                FROM Task
                WHERE Implementation__c IN :implementationIds
                AND TrackingOps_Task_Key__c != null
                WITH USER_MODE
            ]) {
                authorizedKeyedTaskIds.add(taskRecord.Id);
                Boolean incomplete = taskRecord.Status != 'Completed';
                if (incomplete) incompleteImplementationIds.add(taskRecord.Implementation__c);
                if (taskRecord.TrackingOps_Task_Key__c.contains(':onboarding:')) {
                    onboardingImplementationIds.add(taskRecord.Implementation__c);
                    if (incomplete) incompleteOnboardingImplementationIds.add(taskRecord.Implementation__c);
                }
            }
            Set<Id> allKeyedTaskIds = new Map<Id, Task>([
                SELECT Id FROM Task WHERE Implementation__c IN :authorizedImplementations.keySet()
                AND TrackingOps_Task_Key__c != null WITH SYSTEM_MODE
            ]).keySet();
            if (authorizedKeyedTaskIds.size() != allKeyedTaskIds.size() || !authorizedKeyedTaskIds.containsAll(allKeyedTaskIds)) {
                throw new TaskLifecycleException('TASK_SCOPE_INVALID');
            }

            Map<Id, String> updateFailures = updateImplementations(
                authorizedImplementations.keySet(), incompleteImplementationIds, onboardingImplementationIds, incompleteOnboardingImplementationIds
            );
            populateResults(results, incompleteImplementationIds, updateFailures);
        } catch (Exception caughtException) {
            failAll(results, errorCode(caughtException));
        }
        return results;
    }

    private static List<Result> initializeResults(List<Request> requests) {
        List<Result> results = new List<Result>();
        if (requests == null) return results;
        for (Request request : requests) {
            Result result = new Result();
            result.implementationId = request == null ? null : request.implementationId;
            results.add(result);
        }
        return results;
    }

    private static void assertAccess() {
        if (!Schema.sObjectType.Task.isAccessible()
            || !Schema.sObjectType.Task.fields.Implementation__c.isAccessible()
            || !Schema.sObjectType.Task.fields.Status.isAccessible()
            || !Schema.sObjectType.Task.fields.TrackingOps_Task_Key__c.isAccessible()
            || !Schema.sObjectType.Implementation__c.isAccessible()) {
            throw new TaskLifecycleException('ACCESS_DENIED');
        }
    }

    private static Map<Id, String> updateImplementations(
        Set<Id> implementationIds,
        Set<Id> incompleteImplementationIds,
        Set<Id> onboardingImplementationIds,
        Set<Id> incompleteOnboardingImplementationIds
    ) {
        List<Implementation__c> updates = new List<Implementation__c>();
        for (Id implementationId : implementationIds) {
            updates.add(new Implementation__c(
                Id = implementationId,
                Ready_For_Revalidation__c = !incompleteImplementationIds.contains(implementationId),
                Required_Onboarding_Tasks_Complete__c = onboardingImplementationIds.contains(implementationId)
                    && !incompleteOnboardingImplementationIds.contains(implementationId)
            ));
        }
        Map<Id, String> failures = new Map<Id, String>();
        // This is intentionally a narrow server-owned write: every target was first visible to
        // the invoking user in USER_MODE and values are computed only from that user's keyed Tasks.
        // The two fields remain read-only to prevent direct forged go-live prerequisites.
        Database.SaveResult[] saveResults = Database.update(updates, false, AccessLevel.SYSTEM_MODE);
        for (Integer index = 0; index < saveResults.size(); index++) {
            Database.SaveResult saveResult = saveResults[index];
            if (!saveResult.isSuccess()) failures.put(updates[index].Id, 'RECONCILIATION_UPDATE_FAILED');
        }
        return failures;
    }

    private static void populateResults(List<Result> results, Set<Id> incompleteImplementationIds, Map<Id, String> failures) {
        for (Result result : results) {
            if (result.implementationId == null) {
                result.errorCode = 'INVALID_INPUT';
            } else if (failures.containsKey(result.implementationId)) {
                result.errorCode = failures.get(result.implementationId);
            } else {
                result.readyForRevalidation = !incompleteImplementationIds.contains(result.implementationId);
            }
        }
    }

    private static void failInvalidRequests(List<Result> results) { for (Result result : results) result.errorCode = 'INVALID_INPUT'; }
    private static void failAll(List<Result> results, String code) { for (Result result : results) result.errorCode = result.implementationId == null ? 'INVALID_INPUT' : code; }
    private static String errorCode(Exception caughtException) {
        String message = caughtException.getMessage();
        return message == 'ACCESS_DENIED' || message == 'IMPLEMENTATION_SCOPE_INVALID' || message == 'TASK_SCOPE_INVALID' ? message : 'RECONCILIATION_FAILED';
    }
    private class TaskLifecycleException extends Exception {}
}
