trigger ValidationRunImmutability on Validation_Run__c (before update) {
    ValidationRunImmutabilityService.enforce(Trigger.new, Trigger.oldMap);
}
