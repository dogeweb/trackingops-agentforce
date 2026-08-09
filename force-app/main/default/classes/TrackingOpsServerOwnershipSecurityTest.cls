@IsTest
private class TrackingOpsServerOwnershipSecurityTest {
    @TestSetup
    static void setupRecords() {
        TrackingOpsValidationTestFactory.implementationRecord();
    }

    @IsTest
    static void minimumAccessCannotForgeValidationOrRemediationAuthority() {
        List<Profile> minimumProfiles = [SELECT Id FROM Profile WHERE Name = 'Minimum Access - Salesforce' LIMIT 1];
        // Some scratch/developer org templates do not expose this standard profile. The metadata
        // restrictions remain deployable there; execute the negative runtime proof where available.
        if (minimumProfiles.isEmpty()) return;
        User baseline = new User(Alias = 'topmin', Email = 'minimum.access@test.invalid',
            EmailEncodingKey = 'UTF-8', LastName = 'Minimum Access', LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US', ProfileId = minimumProfiles[0].Id, TimeZoneSidKey = 'America/Los_Angeles',
            Username = 'minimum.access.' + Datetime.now().getTime() + '@test.invalid');
        Database.insert(baseline, true, AccessLevel.SYSTEM_MODE);
        PermissionSet consultant = [SELECT Id FROM PermissionSet WHERE Name = 'TrackingOps_Implementation_Consultant' LIMIT 1];
        Database.insert(new PermissionSetAssignment(AssigneeId = baseline.Id, PermissionSetId = consultant.Id), true, AccessLevel.SYSTEM_MODE);
        Implementation__c implementation = [SELECT Id FROM Implementation__c LIMIT 1];

        System.runAs(baseline) {
            Validation_Run__c fakeRun = new Validation_Run__c(Name = 'Forged Pass', Implementation__c = implementation.Id,
                Execution_Id__c = 'forged-pass', Started_At__c = System.now().addHours(-1), Completed_At__c = System.now(),
                Window_Start__c = System.now().addHours(-1), Window_End__c = System.now(), Coverage_Percent__c = 100,
                Overall_Status__c = 'Pass', Telemetry_Source__c = 'Core Fallback', Evidence_At__c = System.now());
            System.assertEquals(false, Database.insert(fakeRun, false, AccessLevel.USER_MODE).isSuccess());

            Validation_Finding__c fakeFinding = new Validation_Finding__c(Name = 'Forged resolution', Implementation__c = implementation.Id,
                Type__c = 'Missing Event', Severity__c = 'Critical', Status__c = 'Resolved');
            System.assertEquals(false, Database.insert(fakeFinding, false, AccessLevel.USER_MODE).isSuccess());

            Task fakeTask = new Task(Subject = 'Forged remediation', Status = 'Completed', Priority = 'High',
                ActivityDate = Date.today(), WhatId = implementation.Id, Implementation__c = implementation.Id,
                TrackingOps_Task_Key__c = 'forged:remediation:task');
            System.assertEquals(false, Database.insert(fakeTask, false, AccessLevel.USER_MODE).isSuccess());

            Implementation__c forgedLive = new Implementation__c(Id = implementation.Id, Status__c = 'Live', Readiness_Score__c = 100,
                Latest_Validation_Status__c = 'Pass', Latest_Evidence_At__c = System.now(), Open_Blocking_Findings__c = 0,
                Required_Onboarding_Tasks_Complete__c = true);
            System.assertEquals(false, Database.update(forgedLive, false, AccessLevel.USER_MODE).isSuccess());
        }
        System.assertNotEquals('Live', [SELECT Status__c FROM Implementation__c WHERE Id = :implementation.Id].Status__c);
        System.assertEquals(0, [SELECT COUNT() FROM Validation_Run__c WHERE Execution_Id__c = 'forged-pass']);
    }
}
