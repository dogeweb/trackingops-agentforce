@IsTest
private class TrackingOpsServiceCoverageTest {
    @TestSetup
    static void createTrackingOpsAdminUser() {
        PermissionSet admin = [SELECT Id FROM PermissionSet WHERE Name = 'TrackingOps_Admin' LIMIT 1];
        User testUser = new User(Alias = 'topsadm', Email = 'trackingops.admin@test.invalid',
            EmailEncodingKey = 'UTF-8', LastName = 'TrackingOps Admin', LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US', ProfileId = UserInfo.getProfileId(), TimeZoneSidKey = 'America/Los_Angeles',
            Username = 'trackingops.admin.' + String.valueOf(Datetime.now().getTime()) + '@test.invalid');
        Database.insert(testUser, true, AccessLevel.SYSTEM_MODE);
        Database.insert(new PermissionSetAssignment(AssigneeId = testUser.Id, PermissionSetId = admin.Id), true, AccessLevel.SYSTEM_MODE);
    }

    private static User trackingOpsAdmin() { return [SELECT Id FROM User WHERE Alias = 'topsadm' LIMIT 1]; }

    @IsTest
    static void coreProviderFiltersScopedEvidenceAndEmptyRequests() {
        System.runAs(trackingOpsAdmin()) {
        Implementation__c implementation = TrackingOpsValidationTestFactory.implementationRecord();
        Asset asset = TrackingOpsValidationTestFactory.assetRecord(implementation.Id);
        Observed_Telemetry__c valid = observed(implementation.Id, asset.Id, 'page_view', System.now(), 'valid-coverage');
        Observed_Telemetry__c wrongProvider = observed(implementation.Id, asset.Id, 'page_view', System.now(), 'wrong-provider');
        wrongProvider.Provider__c = 'Untrusted';
        wrongProvider.Evidence_Hash__c = CoreTelemetryProvider.evidenceHash(wrongProvider);
        TrackingOpsValidationTestFactory.insertTestOnly(new List<SObject>{valid, wrongProvider});
        CoreTelemetryProvider provider = new CoreTelemetryProvider();
        System.assertEquals(0, provider.getEvidence(null).size(), 'An empty request set cannot read unscoped telemetry.');
        List<TelemetryEvidence> evidence = provider.getEvidence(new List<TrackingPlanValidator.ValidationRequest>{
            TrackingOpsValidationTestFactory.request(implementation.Id, false, 'provider-coverage')
        });
        System.assertEquals(1, evidence.size());
        System.assertEquals('Core Fallback', evidence[0].sourceType);
        System.assertEquals('valid-coverage', evidence[0].externalEvidenceId);
        }
    }

    @IsTest
    static void coreProviderRejectsUnscopedAndIncompleteFallbackRecords() {
        System.runAs(trackingOpsAdmin()) {
        Implementation__c implementation = TrackingOpsValidationTestFactory.implementationRecord();
        Asset includedAsset = TrackingOpsValidationTestFactory.assetRecord(implementation.Id);
        Asset excludedAsset = TrackingOpsValidationTestFactory.assetRecord(implementation.Id);
        Observed_Telemetry__c noProvenance = observed(implementation.Id, includedAsset.Id, 'page_view', System.now(), 'no-provenance');
        noProvenance.Provenance__c = null;
        noProvenance.Evidence_Hash__c = CoreTelemetryProvider.evidenceHash(noProvenance);
        Observed_Telemetry__c badHash = observed(implementation.Id, includedAsset.Id, 'page_view', System.now(), 'bad-hash');
        badHash.Evidence_Hash__c = 'tampered';
        TrackingOpsValidationTestFactory.insertTestOnly(new List<SObject>{noProvenance, badHash});
        CoreTelemetryProvider provider = new CoreTelemetryProvider();
        TrackingPlanValidator.ValidationRequest incomplete = new TrackingPlanValidator.ValidationRequest();
        incomplete.implementationId = implementation.Id;
        System.assertEquals(0, provider.getEvidence(new List<TrackingPlanValidator.ValidationRequest>{incomplete}).size());
        TrackingPlanValidator.ValidationRequest assetScoped = TrackingOpsValidationTestFactory.request(implementation.Id, false, 'unmatched-asset');
        assetScoped.assetId = excludedAsset.Id;
        System.assertEquals(0, provider.getEvidence(new List<TrackingPlanValidator.ValidationRequest>{assetScoped}).size());
        }
    }

    @IsTest
    static void persistenceReusesRunAndOnlyAuthoritativeRunsUpdateImplementation() {
        System.runAs(trackingOpsAdmin()) {
        Implementation__c implementation = TrackingOpsValidationTestFactory.implementationRecord();
        Asset asset = TrackingOpsValidationTestFactory.assetRecord(implementation.Id);
        TrackingOpsValidationTestFactory.requirement(implementation.Id, asset.Id, 'page_view', null, null, 'High');
        TelemetryEvidence evidence = TrackingOpsValidationTestFactory.evidence(implementation.Id, asset.Id, 'page_view', null, null);
        ValidationService.Evaluation authoritative = ValidationService.evaluate(new List<TrackingPlanValidator.ValidationRequest>{
            TrackingOpsValidationTestFactory.request(implementation.Id, false, 'persist-coverage')
        }, new TrackingOpsValidationTestFactory.FakeProvider(new List<TelemetryEvidence>{evidence}))[0];
        Map<String, ValidationPersistenceService.PersistedResult> first = ValidationPersistenceService.persist(new List<ValidationService.Evaluation>{authoritative});
        Map<String, ValidationPersistenceService.PersistedResult> replay = ValidationPersistenceService.persist(new List<ValidationService.Evaluation>{authoritative});
        System.assertEquals(first.get('persist-coverage').runId, replay.get('persist-coverage').runId);
        System.assertEquals(true, replay.get('persist-coverage').reused);
        System.assertEquals('Pass', [SELECT Latest_Validation_Status__c FROM Implementation__c WHERE Id = :implementation.Id].Latest_Validation_Status__c);
        }
    }

    @IsTest
    static void readinessControllerReportsEmptyBlockedSuccessAndStaleEvidence() {
        System.runAs(trackingOpsAdmin()) {
        Implementation__c implementation = TrackingOpsValidationTestFactory.implementationRecord();
        TrackingReadinessPanelController.PanelData empty = TrackingReadinessPanelController.getPanel(implementation.Id);
        System.assertEquals('EMPTY', empty.state);
        System.assertEquals('VALIDATION_EVIDENCE_UNAVAILABLE', empty.errorCode);
        Asset asset = TrackingOpsValidationTestFactory.assetRecord(implementation.Id);
        Validation_Run__c run = runFor(implementation.Id, 'Fail', System.now(), 'panel-blocked');
        Validation_Finding__c finding = new Validation_Finding__c(Name = 'Panel blocker', Implementation__c = implementation.Id,
            Validation_Run__c = run.Id, Asset__c = asset.Id, Type__c = 'Duplicate Spike', Severity__c = 'High',
            Status__c = 'Open', Evidence__c = 'Synthetic duplicate evidence', Suggested_Action__c = 'Correct duplicate dispatch');
        TrackingOpsValidationTestFactory.insertTestOnly(new List<SObject>{finding});
        Implementation__c updateBlocked = new Implementation__c(Id = implementation.Id, Latest_Validation_Run__c = run.Id,
            Readiness_Score__c = 0, Health__c = 'Blocked', Telemetry_Mode__c = 'Core Fallback');
        Database.update(new List<SObject>{updateBlocked}, true, AccessLevel.SYSTEM_MODE);
        TrackingReadinessPanelController.PanelData blocked = TrackingReadinessPanelController.getPanel(implementation.Id);
        System.assertEquals('BLOCKED', blocked.state);
        System.assertEquals(1, blocked.highCount);
        System.assertEquals('Web', blocked.affectedPlatforms);
        System.assertEquals('Correct duplicate dispatch', blocked.nextAction);
        // Validation Runs are append-only; insert historical evidence rather than mutating a run.
        Validation_Run__c staleRun = runFor(implementation.Id, 'Fail', System.now(), System.now().addHours(-25), 'panel-stale');
        Database.update(new List<SObject>{new Implementation__c(Id = implementation.Id, Latest_Validation_Run__c = staleRun.Id)}, true, AccessLevel.SYSTEM_MODE);
        TrackingReadinessPanelController.PanelData stale = TrackingReadinessPanelController.getPanel(implementation.Id);
        System.assertEquals('STALE', stale.state);
        System.assertEquals(staleRun.Evidence_At__c, stale.validationEvidenceAt);
        System.assertEquals(staleRun.Completed_At__c, stale.validationCompletedAt);
        System.assertEquals('ERROR', TrackingReadinessPanelController.getPanel(null).state);
        }
    }

    @IsTest
    static void taskLifecycleSeparatesOnboardingCompletionFromRevalidationWorkInBulk() {
        System.runAs(trackingOpsAdmin()) {
        Implementation__c noTaskImplementation = TrackingOpsValidationTestFactory.implementationRecord();
        Implementation__c onboardingImplementation = TrackingOpsValidationTestFactory.implementationRecord();
        Implementation__c bulkOpenImplementation = TrackingOpsValidationTestFactory.implementationRecord();
        Task onboarding = taskFor(onboardingImplementation.Id, 'onboarding', 'Not Started');
        Task completedOnboarding = taskFor(bulkOpenImplementation.Id, 'onboarding', 'Completed');
        Task openRemediation = taskFor(bulkOpenImplementation.Id, 'remediation', 'Not Started');
        TrackingOpsValidationTestFactory.insertTestOnly(new List<SObject>{onboarding, completedOnboarding, openRemediation});

        List<TaskLifecycleService.Result> initial = TaskLifecycleService.reconcile(new List<TaskLifecycleService.Request>{
            taskRequest(noTaskImplementation.Id), taskRequest(onboardingImplementation.Id), taskRequest(bulkOpenImplementation.Id)
        });
        System.assertEquals(true, initial[0].readyForRevalidation, 'No TrackingOps Tasks leave the revalidation signal clear.');
        System.assertEquals(false, initial[1].readyForRevalidation, 'An open onboarding Task blocks revalidation.');
        System.assertEquals(false, initial[2].readyForRevalidation, 'An open remediation Task blocks revalidation independently.');
        Map<Id, Implementation__c> initialStates = new Map<Id, Implementation__c>([
            SELECT Ready_For_Revalidation__c, Required_Onboarding_Tasks_Complete__c
            FROM Implementation__c WHERE Id IN :new Set<Id>{noTaskImplementation.Id, onboardingImplementation.Id, bulkOpenImplementation.Id}
        ]);
        System.assertEquals(false, initialStates.get(noTaskImplementation.Id).Required_Onboarding_Tasks_Complete__c, 'No onboarding Tasks must never satisfy the Live prerequisite.');
        System.assertEquals(false, initialStates.get(onboardingImplementation.Id).Required_Onboarding_Tasks_Complete__c, 'An open onboarding Task is incomplete.');
        System.assertEquals(true, initialStates.get(bulkOpenImplementation.Id).Required_Onboarding_Tasks_Complete__c, 'Completed onboarding Tasks satisfy their prerequisite despite open remediation work.');

        onboarding.Status = 'Completed';
        Database.update(new List<SObject>{onboarding}, true, AccessLevel.SYSTEM_MODE);
        TaskLifecycleService.Result completed = TaskLifecycleService.reconcile(new List<TaskLifecycleService.Request>{taskRequest(onboardingImplementation.Id)})[0];
        Implementation__c completedState = [SELECT Ready_For_Revalidation__c, Required_Onboarding_Tasks_Complete__c FROM Implementation__c WHERE Id = :onboardingImplementation.Id];
        System.assertEquals(true, completed.readyForRevalidation, 'Completing the only TrackingOps Task restores revalidation readiness.');
        System.assertEquals(true, completedState.Ready_For_Revalidation__c);
        System.assertEquals(true, completedState.Required_Onboarding_Tasks_Complete__c);
        TaskLifecycleService.Result invalidScope = TaskLifecycleService.reconcile(new List<TaskLifecycleService.Request>{taskRequest(UserInfo.getUserId())})[0];
        System.assertEquals('IMPLEMENTATION_SCOPE_INVALID', invalidScope.errorCode, 'The lifecycle action must not system-write an arbitrary ID.');
        System.assertEquals(0, TaskLifecycleService.reconcile(null).size());
        RemediationApprovalService.PendingRequest invalid = new RemediationApprovalService.PendingRequest();
        System.assertEquals('Failed', RemediationRecommendationService.create(new List<RemediationApprovalService.PendingRequest>{invalid})[0].outcome);
        }
    }

    @IsTest
    static void approvalRejectsInvalidOrStaleServerSnapshotsWithoutCreatingWork() {
        System.runAs(trackingOpsAdmin()) {
        Id findingId = createFinding();
        Id implementationId = [SELECT Implementation__c FROM Validation_Finding__c WHERE Id = :findingId].Implementation__c;
        RemediationApprovalService.PendingRequest pendingRequest = new RemediationApprovalService.PendingRequest();
        pendingRequest.implementationId = implementationId; pendingRequest.findingId = findingId;
        RemediationApprovalService.Result pending = RemediationRecommendationService.create(new List<RemediationApprovalService.PendingRequest>{pendingRequest})[0];
        System.assertEquals('Pending Approval', pending.outcome);
        RemediationApprovalService.DecisionRequest invalid = new RemediationApprovalService.DecisionRequest();
        invalid.recommendationId = pending.recommendationId; invalid.decision = 'Approve'; invalid.approvalNonce = 'wrong'; invalid.recommendationVersion = pending.recommendationVersion;
        RemediationApprovalService.Result rejected = RemediationApprovalService.decideAndExecute(new List<RemediationApprovalService.DecisionRequest>{invalid})[0];
        System.assertEquals('Failed', rejected.outcome);
        System.assertEquals('APPROVAL_STATE_INVALID', rejected.errorCode);
        System.assertEquals(0, [SELECT count() FROM Case]);
        System.assertEquals(0, [SELECT count() FROM Task WHERE Subject = 'Remediate tracking blocker']);
        }
    }

    @IsTest
    static void approvalCreatesOneRoutedCaseAndTaskOnlyAfterMatchingApproval() {
        System.runAs(trackingOpsAdmin()) {
        System.assertEquals(1, [SELECT COUNT() FROM Group WHERE Type = 'Queue' AND DeveloperName = 'TrackingOps_Remediation'],
            'The deployable TrackingOps Remediation queue is required by the approval service.');
        Id findingId = createFinding();
        Id implementationId = [SELECT Implementation__c FROM Validation_Finding__c WHERE Id = :findingId].Implementation__c;
        RemediationApprovalService.PendingRequest pendingRequest = new RemediationApprovalService.PendingRequest();
        pendingRequest.implementationId = implementationId; pendingRequest.findingId = findingId;
        RemediationApprovalService.Result pending = RemediationRecommendationService.create(new List<RemediationApprovalService.PendingRequest>{pendingRequest})[0];
        RemediationApprovalService.DecisionRequest approve = new RemediationApprovalService.DecisionRequest();
        approve.recommendationId = pending.recommendationId; approve.decision = 'Approve'; approve.approvalNonce = pending.approvalNonce;
        approve.recommendationVersion = pending.recommendationVersion;
        RemediationApprovalService.Result result = RemediationApprovalService.decideAndExecute(new List<RemediationApprovalService.DecisionRequest>{approve})[0];
        System.assertEquals('Succeeded', result.outcome);
        System.assertNotEquals(null, result.caseId);
        System.assertNotEquals(null, result.taskId);
        Agent_Recommendation__c stored = [SELECT Decision__c, Execution_Status__c, Case__c, Created_Task_Id__c FROM Agent_Recommendation__c WHERE Id = :pending.recommendationId];
        System.assertEquals('Approved', stored.Decision__c);
        System.assertEquals('Succeeded', stored.Execution_Status__c);
        System.assertEquals(result.caseId, stored.Case__c);
        System.assertEquals(String.valueOf(result.taskId), stored.Created_Task_Id__c);
        System.assertEquals('Blocked', [SELECT Health__c FROM Implementation__c WHERE Id = :implementationId].Health__c);
        }
    }

    private static Observed_Telemetry__c observed(Id implementationId, Id assetId, String eventName, Datetime seenAt, String externalId) {
        Observed_Telemetry__c record = new Observed_Telemetry__c(Name = 'Synthetic observed ' + externalId,
            Implementation__c = implementationId, Asset__c = assetId, Event_Name__c = eventName, Observed_Count__c = 2,
            Last_Seen_At__c = seenAt, Duplicate_Rate__c = 0, Valid_Property_Rate__c = 100,
            Provider__c = 'CoreFallback', Provenance__c = 'Synthetic test fixture', External_Evidence_Id__c = externalId);
        record.Evidence_Hash__c = CoreTelemetryProvider.evidenceHash(record);
        return record;
    }

    private static Validation_Run__c runFor(Id implementationId, String status, Datetime completedAt, String executionId) {
        return runFor(implementationId, status, completedAt, completedAt, executionId);
    }
    private static Validation_Run__c runFor(Id implementationId, String status, Datetime completedAt, Datetime evidenceAt, String executionId) {
        Validation_Run__c record = new Validation_Run__c(Name = 'Synthetic run ' + executionId, Implementation__c = implementationId,
            Started_At__c = completedAt.addMinutes(-1), Completed_At__c = completedAt, Window_Start__c = completedAt.addHours(-1),
            Window_End__c = completedAt, Evidence_At__c = evidenceAt, Overall_Status__c = status, Telemetry_Source__c = 'Core Fallback', Execution_Id__c = executionId,
            Scope_Fingerprint__c = TrackingScopeFingerprint.forImplementation(implementationId));
        TrackingOpsValidationTestFactory.insertTestOnly(new List<SObject>{record});
        return record;
    }

    private static Task taskFor(Id implementationId, String taskType, String status) {
        return new Task(Subject = 'Synthetic ' + taskType + ' task', Status = status, Priority = 'Normal',
            ActivityDate = Date.today(), WhatId = implementationId, Implementation__c = implementationId,
            TrackingOps_Task_Key__c = implementationId + ':' + taskType + ':coverage');
    }

    private static TaskLifecycleService.Request taskRequest(Id implementationId) {
        TaskLifecycleService.Request request = new TaskLifecycleService.Request();
        request.implementationId = implementationId;
        return request;
    }

    private static Id createFinding() {
        Implementation__c implementation = TrackingOpsValidationTestFactory.implementationRecord();
        Asset asset = TrackingOpsValidationTestFactory.assetRecord(implementation.Id);
        Validation_Run__c run = runFor(implementation.Id, 'Fail', System.now(), 'approval-coverage');
        Validation_Finding__c finding = new Validation_Finding__c(Name = 'Synthetic approval finding', Implementation__c = implementation.Id,
            Validation_Run__c = run.Id, Asset__c = asset.Id, Type__c = 'Missing Property', Severity__c = 'Critical',
            Status__c = 'Open', Evidence__c = 'Synthetic evidence', Suggested_Action__c = 'Correct synthetic telemetry');
        TrackingOpsValidationTestFactory.insertTestOnly(new List<SObject>{finding});
        return finding.Id;
    }
}
