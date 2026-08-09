@IsTest
private class TrackingOpsIntendedUserSecurityTest {
    private static Integer testKeySequence = 0;
    @TestSetup
    static void setupUsers() {
        Map<String, Id> permissionSetIds = new Map<String, Id>();
        for (PermissionSet item : [SELECT Id, Name FROM PermissionSet WHERE Name IN ('TrackingOps_Implementation_Consultant', 'TrackingOps_Agent_User')]) {
            permissionSetIds.put(item.Name, item.Id);
        }
        User consultant = userFor('topscon', 'Consultant');
        User agent = userFor('topsagt', 'Agent');
        User derivedFieldUser = userFor('topsdrv', 'Derived Fields');
        derivedFieldUser.ProfileId = [SELECT Id FROM Profile WHERE Name = 'Minimum Access - Salesforce' LIMIT 1].Id;
        Database.insert(new List<User>{consultant, agent, derivedFieldUser}, true, AccessLevel.SYSTEM_MODE);
        Database.insert(new List<PermissionSetAssignment>{
            new PermissionSetAssignment(AssigneeId = consultant.Id, PermissionSetId = permissionSetIds.get('TrackingOps_Implementation_Consultant')),
            new PermissionSetAssignment(AssigneeId = agent.Id, PermissionSetId = permissionSetIds.get('TrackingOps_Agent_User')),
            new PermissionSetAssignment(AssigneeId = derivedFieldUser.Id, PermissionSetId = permissionSetIds.get('TrackingOps_Implementation_Consultant'))
        }, true, AccessLevel.SYSTEM_MODE);
    }

    @IsTest
    static void consultantOwnedBulkHandoffHandlesValidInvalidAndReplayWithoutDuplicates() {
        User consultant = consultant();
        System.runAs(consultant) {
            Opportunity validFirst = opportunityFor('First valid', consultant.Id, true);
            Opportunity invalid = opportunityFor('No recognized scope', consultant.Id, false);
            Opportunity validSecond = opportunityFor('Second valid', consultant.Id, true);
            List<ClosedWonHandoffService.Request> firstRequests = new List<ClosedWonHandoffService.Request>{
                requestFor(validFirst.Id), requestFor(invalid.Id), requestFor(validSecond.Id)
            };
            List<ClosedWonHandoffService.Result> first = ClosedWonHandoffService.handoff(firstRequests);
            System.assertEquals(true, first[0].succeeded, first[0].errorCode + ': ' + first[0].errorMessage);
            System.assertEquals('RECOGNIZED_SCOPE_REQUIRED', first[1].errorCode);
            System.assertEquals(true, first[2].succeeded);
            Map<Id, Implementation__c> byOpportunity = new Map<Id, Implementation__c>();
            for (Implementation__c implementation : [
                SELECT Id, Opportunity__c, OwnerId, Implementation_Consultant__c
                FROM Implementation__c WHERE Opportunity__c IN :new Set<Id>{validFirst.Id, validSecond.Id}
            ]) byOpportunity.put(implementation.Opportunity__c, implementation);
            System.assertEquals(2, byOpportunity.size());
            for (Implementation__c implementation : byOpportunity.values()) {
                System.assertEquals(consultant.Id, implementation.OwnerId, 'Private record ownership must follow the Opportunity owner.');
                System.assertEquals(consultant.Id, implementation.Implementation_Consultant__c, 'The delivery lookup must match record ownership.');
            }
            List<ClosedWonHandoffService.Result> replay = ClosedWonHandoffService.handoff(new List<ClosedWonHandoffService.Request>{
                requestFor(validFirst.Id), requestFor(validSecond.Id), requestFor(invalid.Id)
            });
            System.assertEquals(true, replay[0].alreadyExists);
            System.assertEquals(true, replay[1].alreadyExists);
            System.assertEquals('RECOGNIZED_SCOPE_REQUIRED', replay[2].errorCode);
            System.assertEquals(2, [SELECT count() FROM Implementation__c WHERE Opportunity__c IN :new Set<Id>{validFirst.Id, validSecond.Id}]);
            Set<Id> implementationIds = new Map<Id, Implementation__c>(byOpportunity.values()).keySet();
            System.assertEquals(2, [SELECT count() FROM Asset WHERE Implementation__c IN :implementationIds]);
            System.assertEquals(12, [SELECT count() FROM Task WHERE Implementation__c IN :implementationIds]);
        }
    }

    @IsTest
    static void agentCannotObtainApprovalAuthorityAndConsultantCannotCrossImplementationBoundary() {
        User agent = agent();
        System.runAs(agent) {
            System.assertEquals(false, FeatureManagement.checkPermission('Approve_TrackingOps_Remediation'));
            RemediationApprovalService.PendingRequest denied = new RemediationApprovalService.PendingRequest();
            denied.implementationId = UserInfo.getUserId(); denied.findingId = UserInfo.getUserId();
            System.assertEquals('REMEDIATION_PERMISSION_REQUIRED', RemediationApprovalService.createPending(new List<RemediationApprovalService.PendingRequest>{denied})[0].errorCode);
        }
        User consultant = consultant();
        System.runAs(consultant) {
            System.assertEquals(true, FeatureManagement.checkPermission('Approve_TrackingOps_Remediation'));
            Implementation__c first = implementationFor('First account');
            Implementation__c second = implementationFor('Second account');
            Asset asset = new Asset(Name = 'Scoped asset', AccountId = first.Account__c, Implementation__c = first.Id, Platform__c = 'Web');
            TrackingOpsValidationTestFactory.insertTestOnly(new List<SObject>{asset});
            Validation_Run__c run = new Validation_Run__c(Name = 'Scoped run', Implementation__c = first.Id,
                Started_At__c = System.now().addMinutes(-2), Completed_At__c = System.now(), Window_Start__c = System.now().addHours(-1),
                Window_End__c = System.now(), Evidence_At__c = System.now(), Overall_Status__c = 'Fail', Telemetry_Source__c = 'Test Only', Execution_Id__c = nextTestKey());
            TrackingOpsValidationTestFactory.insertTestOnly(new List<SObject>{run});
            Validation_Finding__c finding = new Validation_Finding__c(Name = 'Scoped finding', Implementation__c = first.Id,
                Validation_Run__c = run.Id, Asset__c = asset.Id, Type__c = 'Missing Property', Severity__c = 'Critical', Status__c = 'Open',
                Evidence__c = 'Synthetic cross-account scope evidence', Suggested_Action__c = 'Correct the synthetic property.');
            TrackingOpsValidationTestFactory.insertTestOnly(new List<SObject>{finding});
            RemediationApprovalService.PendingRequest crossScope = new RemediationApprovalService.PendingRequest();
            crossScope.implementationId = second.Id; crossScope.findingId = finding.Id;
            System.assertEquals('RELATIONSHIP_INVALID', RemediationApprovalService.createPending(new List<RemediationApprovalService.PendingRequest>{crossScope})[0].errorCode);
        }
    }

    @IsTest
    static void consultantCannotForgeDerivedTaskSignalsButAuthorizedLifecycleReconciles() {
        User consultant = derivedFieldUser();
        System.runAs(consultant) {
            Implementation__c implementation = implementationFor('Derived signal scope');
            Task keyedTask = new Task(Subject = 'Scoped keyed task', Status = 'Completed', Priority = 'Normal', ActivityDate = Date.today(),
                WhatId = implementation.Id, Implementation__c = implementation.Id, TrackingOps_Task_Key__c = implementation.Opportunity__c + ':onboarding:scope');
            TrackingOpsValidationTestFactory.insertTestOnly(new List<SObject>{keyedTask});
            Database.SaveResult direct = Database.update(new Implementation__c(Id = implementation.Id,
                Ready_For_Revalidation__c = true, Required_Onboarding_Tasks_Complete__c = true), false, AccessLevel.USER_MODE);
            System.assertEquals(false, direct.isSuccess(), 'Derived readiness flags are readable but never directly editable.');
            TaskLifecycleService.Request request = new TaskLifecycleService.Request(); request.implementationId = implementation.Id;
            TaskLifecycleService.Result reconciled = TaskLifecycleService.reconcile(new List<TaskLifecycleService.Request>{request})[0];
            System.assertEquals(null, reconciled.errorCode);
            System.assertEquals(true, reconciled.readyForRevalidation);
            Implementation__c stored = [SELECT Ready_For_Revalidation__c, Required_Onboarding_Tasks_Complete__c FROM Implementation__c WHERE Id = :implementation.Id];
            System.assertEquals(true, stored.Ready_For_Revalidation__c);
            System.assertEquals(true, stored.Required_Onboarding_Tasks_Complete__c);
        }
    }

    @IsTest
    static void handoffDerivesStableTelemetryKeysWithoutSalesforceIds() {
        User consultant = consultant();
        System.runAs(consultant) {
            Opportunity opportunity = opportunityFor('Stable telemetry key', consultant.Id, true);
            Database.update(new Opportunity(Id = opportunity.Id, TrackingOps_Telemetry_Key__c = 'LCI-FY27'), true, AccessLevel.SYSTEM_MODE);
            ClosedWonHandoffService.Result result = ClosedWonHandoffService.handoff(new List<ClosedWonHandoffService.Request>{requestFor(opportunity.Id)})[0];
            System.assertEquals(true, result.succeeded, result.errorCode + ': ' + result.errorMessage);
            System.assertEquals('LCI-FY27-IMPLEMENTATION', [SELECT Telemetry_Key__c FROM Implementation__c WHERE Id = :result.implementationId].Telemetry_Key__c);
            Map<String, String> keysByPlatform = new Map<String, String>();
            for (Asset asset : [SELECT Platform__c, Telemetry_Key__c FROM Asset WHERE Implementation__c = :result.implementationId]) keysByPlatform.put(asset.Platform__c, asset.Telemetry_Key__c);
            System.assertEquals('LCI-FY27-WEB-PROD', keysByPlatform.get('Web'));
            System.assertEquals(1, keysByPlatform.size(), 'Web-only scope produces no mobile fixture identifiers.');
        }
    }

    private static User consultant() { return [SELECT Id FROM User WHERE Alias = 'topscon' LIMIT 1]; }
    private static User agent() { return [SELECT Id FROM User WHERE Alias = 'topsagt' LIMIT 1]; }
    private static User derivedFieldUser() { return [SELECT Id FROM User WHERE Alias = 'topsdrv' LIMIT 1]; }
    private static User userFor(String alias, String lastName) {
        return new User(Alias = alias, Email = alias + '@test.invalid', EmailEncodingKey = 'UTF-8', LastName = lastName,
            LanguageLocaleKey = 'en_US', LocaleSidKey = 'en_US', ProfileId = UserInfo.getProfileId(),
            TimeZoneSidKey = 'America/Los_Angeles', Username = alias + '.' + nextTestKey() + '@test.invalid');
    }
    private static ClosedWonHandoffService.Request requestFor(Id opportunityId) {
        ClosedWonHandoffService.Request request = new ClosedWonHandoffService.Request(); request.opportunityId = opportunityId; return request;
    }
    private static Opportunity opportunityFor(String name, Id ownerId, Boolean recognizedScope) {
        Account account = new Account(Name = name + ' account');
        TrackingOpsValidationTestFactory.insertTestOnly(new List<SObject>{account});
        Opportunity opportunity = new Opportunity(Name = name, AccountId = account.Id, OwnerId = ownerId, StageName = 'Closed Won',
            CloseDate = Date.today(), Pricebook2Id = Test.getStandardPricebookId());
        TrackingOpsValidationTestFactory.insertTestOnly(new List<SObject>{opportunity});
        Product2 product = new Product2(Name = name + ' product', IsActive = true, TrackingOps_Platform__c = recognizedScope ? 'Web' : null);
        TrackingOpsValidationTestFactory.insertTestOnly(new List<SObject>{product});
        PricebookEntry entry = new PricebookEntry(Pricebook2Id = Test.getStandardPricebookId(), Product2Id = product.Id, UnitPrice = 1, IsActive = true);
        TrackingOpsValidationTestFactory.insertTestOnly(new List<SObject>{entry});
        TrackingOpsValidationTestFactory.insertTestOnly(new List<SObject>{new OpportunityLineItem(OpportunityId = opportunity.Id, PricebookEntryId = entry.Id, Quantity = 1, TotalPrice = 1)});
        return opportunity;
    }
    private static Implementation__c implementationFor(String name) {
        Account account = new Account(Name = name);
        TrackingOpsValidationTestFactory.insertTestOnly(new List<SObject>{account});
        Opportunity opportunity = new Opportunity(Name = name, AccountId = account.Id, StageName = 'Prospecting', CloseDate = Date.today());
        TrackingOpsValidationTestFactory.insertTestOnly(new List<SObject>{opportunity});
        Implementation__c implementation = new Implementation__c(Name = name, Account__c = account.Id, Opportunity__c = opportunity.Id,
            Source_Opportunity_Key__c = name + '-' + nextTestKey(), OwnerId = UserInfo.getUserId(), Implementation_Consultant__c = UserInfo.getUserId());
        TrackingOpsValidationTestFactory.insertTestOnly(new List<SObject>{implementation});
        return implementation;
    }
    private static String nextTestKey() {
        testKeySequence++;
        return 'security-' + String.valueOf(testKeySequence);
    }
}
