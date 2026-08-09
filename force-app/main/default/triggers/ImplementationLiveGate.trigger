trigger ImplementationLiveGate on Implementation__c (before update) {
    ImplementationLiveGateService.enforce(Trigger.new, Trigger.oldMap);
}
