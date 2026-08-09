@IsTest
private class TrackingOpsP0IntegrityRepairTest {
    @TestSetup
    static void createTrackingOpsAdminUser() {
        PermissionSet admin = [SELECT Id FROM PermissionSet WHERE Name = 'TrackingOps_Admin' LIMIT 1];
        User testUser = new User(Alias = 'topsp0', Email = 'trackingops.p0@test.invalid', EmailEncodingKey = 'UTF-8',
            LastName = 'TrackingOps P0 Admin', LanguageLocaleKey = 'en_US', LocaleSidKey = 'en_US',
            ProfileId = UserInfo.getProfileId(), TimeZoneSidKey = 'America/Los_Angeles',
            Username = 'trackingops.p0.' + String.valueOf(Datetime.now().getTime()) + '@test.invalid');
        insertSystem(new List<SObject>{testUser});
        insertSystem(new List<SObject>{new PermissionSetAssignment(AssigneeId = testUser.Id, PermissionSetId = admin.Id)});
    }
    private static User adminUser() { return [SELECT Id FROM User WHERE Alias = 'topsp0' LIMIT 1]; }

    @IsTest
    static void forgedImplementationAuthorityFieldsCannotBypassLiveGate() {
        System.runAs(adminUser()) {
            Implementation__c implementation = TrackingOpsValidationTestFactory.implementationRecord();
            Asset asset = TrackingOpsValidationTestFactory.assetRecord(implementation.Id);
            insertSystem(new List<SObject>{
                run(implementation.Id, null, 'gate-authoritative', System.now().addHours(-1), System.now()),
                new Task(Subject = 'Synthetic onboarding', Status = 'Completed', Priority = 'Normal', ActivityDate = Date.today(),
                    WhatId = implementation.Id, Implementation__c = implementation.Id, TrackingOps_Task_Key__c = implementation.Id + ':onboarding:gate')
            });
            // All denormalized authority projections are forged on the same Live DML operation.
            Implementation__c forged = new Implementation__c(Id = implementation.Id, Status__c = 'Live', Readiness_Score__c = 100,
                Latest_Validation_Status__c = 'Pass', Latest_Validation_Run__c = [SELECT Id FROM Validation_Run__c WHERE Implementation__c = :implementation.Id LIMIT 1].Id,
                Latest_Evidence_At__c = System.now(), Open_Blocking_Findings__c = 0, Critical_Findings__c = 0,
                Required_Onboarding_Tasks_Complete__c = true, Customer_Signoff__c = true, Tracking_Plan_Reviewed__c = true);
            Database.SaveResult result = Database.update(forged, false, AccessLevel.SYSTEM_MODE);
            System.assertEquals(false, result.isSuccess());
            String combinedErrors = errorMessages(result);
            System.assert(combinedErrors.contains('customer signoff is not recorded'), combinedErrors);
            System.assert(combinedErrors.contains('tracking-plan review is not recorded'), combinedErrors);
        }
    }

    @IsTest
    static void validationRunBusinessAndEvidenceFieldsAreImmutable() {
        System.runAs(adminUser()) {
            Implementation__c implementation = TrackingOpsValidationTestFactory.implementationRecord();
            Validation_Run__c stored = run(implementation.Id, null, 'immutable-run', System.now().addHours(-1), System.now());
            insertSystem(new List<SObject>{stored});
            Validation_Run__c fingerprintMutation = new Validation_Run__c(
                Id = stored.Id,
                Scope_Fingerprint__c = 'v1:' + EncodingUtil.convertToHex(Crypto.generateDigest('SHA-256', Blob.valueOf('forged-scope')))
            );
            Database.SaveResult fingerprintResult = Database.update(fingerprintMutation, false, AccessLevel.SYSTEM_MODE);
            System.assertEquals(false, fingerprintResult.isSuccess());
            System.assert(fingerprintResult.getErrors()[0].getMessage().contains('immutable'));

            stored = [SELECT Id, Overall_Status__c, Coverage_Percent__c, Evidence_At__c FROM Validation_Run__c WHERE Id = :stored.Id];
            stored.Overall_Status__c = 'Fail'; stored.Coverage_Percent__c = 99; stored.Evidence_At__c = System.now().addMinutes(5);
            Database.SaveResult businessResult = Database.update(stored, false, AccessLevel.SYSTEM_MODE);
            System.assertEquals(false, businessResult.isSuccess());
            System.assert(businessResult.getErrors()[0].getMessage().contains('immutable'));
        }
    }

    @IsTest
    static void liveGateRequiresExactlySixCanonicalCompletedOnboardingTasks() {
        System.runAs(adminUser()) {
            Implementation__c implementation = TrackingOpsValidationTestFactory.implementationRecord();
            Opportunity opportunity = [SELECT Id FROM Opportunity WHERE Id = :implementation.Opportunity__c];
            Database.update(new Implementation__c(Id = implementation.Id, Source_Opportunity_Key__c = String.valueOf(opportunity.Id),
                Customer_Signoff__c = true, Tracking_Plan_Reviewed__c = true), true, AccessLevel.SYSTEM_MODE);
            Validation_Run__c canonicalRun = run(implementation.Id, null, 'canonical-six', System.now().addHours(-1), System.now());
            canonicalRun.Telemetry_Source__c = 'Core Fallback';
            insertSystem(new List<SObject>{canonicalRun});
            Database.update(new Implementation__c(Id = implementation.Id, Readiness_Score__c = 100,
                Latest_Validation_Status__c = 'Pass', Latest_Validation_Run__c = canonicalRun.Id,
                Latest_Evidence_At__c = canonicalRun.Evidence_At__c, Open_Blocking_Findings__c = 0,
                Required_Onboarding_Tasks_Complete__c = true), true, AccessLevel.SYSTEM_MODE);
            insertSystem(new List<SObject>{onboardingTask(implementation.Id, String.valueOf(opportunity.Id), 'Sponsor Confirmation', 'Completed')});
            Database.SaveResult oneTaskResult = Database.update(new Implementation__c(Id = implementation.Id, Status__c = 'Live'), false, AccessLevel.SYSTEM_MODE);
            System.assertEquals(false, oneTaskResult.isSuccess());
            System.assert(errorMessages(oneTaskResult).contains('canonical six onboarding Tasks'));

            List<Task> tasks = new List<Task>();
            for (String subject : new List<String>{'Technical Discovery', 'Tracking Plan Import', 'Telemetry Connection', 'Validation'}) {
                tasks.add(onboardingTask(implementation.Id, String.valueOf(opportunity.Id), subject, 'Completed'));
            }
            insertSystem(tasks);
            Database.SaveResult fiveTaskResult = Database.update(new Implementation__c(Id = implementation.Id, Status__c = 'Live'), false, AccessLevel.SYSTEM_MODE);
            System.assertEquals(false, fiveTaskResult.isSuccess());
            System.assert(errorMessages(fiveTaskResult).contains('canonical six onboarding Tasks'));

            insertSystem(new List<SObject>{onboardingTask(implementation.Id, String.valueOf(opportunity.Id), 'Go-Live Review', 'Completed')});
            Database.SaveResult exactResult = Database.update(new Implementation__c(Id = implementation.Id, Status__c = 'Live'), false, AccessLevel.SYSTEM_MODE);
            System.assertEquals(true, exactResult.isSuccess(), errorMessages(exactResult));

            Database.update(new Implementation__c(Id = implementation.Id, Status__c = 'Discovery'), true, AccessLevel.SYSTEM_MODE);
            insertSystem(new List<SObject>{onboardingTask(implementation.Id, String.valueOf(opportunity.Id), 'Unexpected', 'Completed')});
            Database.SaveResult unexpectedResult = Database.update(new Implementation__c(Id = implementation.Id, Status__c = 'Live'), false, AccessLevel.SYSTEM_MODE);
            System.assertEquals(false, unexpectedResult.isSuccess());
            System.assert(errorMessages(unexpectedResult).contains('canonical six onboarding Tasks'));

            Database.update(new Implementation__c(Id = implementation.Id, Source_Opportunity_Key__c = 'malformed-key'), true, AccessLevel.SYSTEM_MODE);
            Database.SaveResult malformedResult = Database.update(new Implementation__c(Id = implementation.Id, Status__c = 'Live'), false, AccessLevel.SYSTEM_MODE);
            System.assertEquals(false, malformedResult.isSuccess());
            System.assert(errorMessages(malformedResult).contains('canonical onboarding key source is malformed'));

            // A historic Pass remains immutable but cannot authorize Live after the validated Asset scope changes.
            Database.update(new Implementation__c(Id = implementation.Id, Source_Opportunity_Key__c = String.valueOf(opportunity.Id)), true, AccessLevel.SYSTEM_MODE);
            Database.delete([SELECT Id FROM Task WHERE Implementation__c = :implementation.Id AND TrackingOps_Task_Key__c LIKE '%Unexpected%'], false, AccessLevel.SYSTEM_MODE);
            Asset scopedAsset = TrackingOpsValidationTestFactory.assetRecord(implementation.Id);
            Validation_Run__c scopedRun = run(implementation.Id, null, 'asset-scope-live', System.now().addHours(-1), System.now().addMinutes(1));
            insertSystem(new List<SObject>{scopedRun});
            Database.update(new Implementation__c(Id=implementation.Id, Status__c='Discovery'), true, AccessLevel.SYSTEM_MODE);
            Database.update(new Asset(Id=scopedAsset.Id, Platform__c='iOS'), true, AccessLevel.SYSTEM_MODE);
            Database.SaveResult changedAssetLive = Database.update(new Implementation__c(Id = implementation.Id, Status__c = 'Live'), false, AccessLevel.SYSTEM_MODE);
            System.assertEquals(false, changedAssetLive.isSuccess());
            System.assert(errorMessages(changedAssetLive).contains('validated tracking scope changed'));
        }
    }

    @IsTest
    static void persistenceRejectsScopeMismatchAndKeepsSameScopeReplayIdempotent() {
        System.runAs(adminUser()) {
            Implementation__c first = TrackingOpsValidationTestFactory.implementationRecord();
            Implementation__c second = TrackingOpsValidationTestFactory.implementationRecord();
            Asset firstAsset = TrackingOpsValidationTestFactory.assetRecord(first.Id);
            Asset secondAsset = TrackingOpsValidationTestFactory.assetRecord(first.Id);
            Datetime startAt = System.now().addHours(-1); Datetime endAt = System.now().addMinutes(1);
            ValidationService.Evaluation original = evaluation(first.Id, null, 'scope-key', startAt, endAt, 'Test Only');
            ValidationPersistenceService.PersistedResult inserted = ValidationPersistenceService.persist(new List<ValidationService.Evaluation>{original}).get('scope-key');
            ValidationPersistenceService.PersistedResult replay = ValidationPersistenceService.persist(new List<ValidationService.Evaluation>{evaluation(first.Id, null, 'scope-key', startAt, endAt, 'Test Only')}).get('scope-key');
            System.assertEquals(inserted.runId, replay.runId); System.assertEquals(true, replay.reused);
            assertScopeMismatch(evaluation(second.Id, null, 'scope-key', startAt, endAt, 'Test Only'));
            assertScopeMismatch(evaluation(first.Id, firstAsset.Id, 'scope-key', startAt, endAt, 'Test Only'));
            assertScopeMismatch(evaluation(first.Id, secondAsset.Id, 'scope-key', startAt, endAt, 'Test Only'));
            assertScopeMismatch(evaluation(first.Id, null, 'scope-key', startAt.addMinutes(-1), endAt, 'Test Only'));
            assertScopeMismatch(evaluation(first.Id, null, 'scope-key', startAt, endAt, 'Core Fallback'));
        }
    }

    @IsTest
    static void duplicateBulkExecutionIdsDoNotOverwriteAndResponseIncludesPersistedEvidence() {
        System.runAs(adminUser()) {
            Implementation__c implementation = TrackingOpsValidationTestFactory.implementationRecord();
            Asset asset = TrackingOpsValidationTestFactory.assetRecord(implementation.Id);
            TrackingOpsValidationTestFactory.requirement(implementation.Id, asset.Id, 'purchase_completed', 'order_value', 'Decimal', 'Critical');
            Datetime startAt = System.now().addHours(-1); Datetime endAt = System.now().addMinutes(1);
            ValidationService.Evaluation first = evaluation(implementation.Id, null, 'duplicate-bulk', startAt, endAt, 'Test Only');
            ValidationService.Evaluation conflicting = evaluation(implementation.Id, asset.Id, 'duplicate-bulk', startAt, endAt, 'Test Only');
            ValidationPersistenceService.PersistedResult duplicate = ValidationPersistenceService.persist(new List<ValidationService.Evaluation>{first, conflicting}).get('duplicate-bulk');
            System.assertEquals('EXECUTION_SCOPE_MISMATCH', duplicate.errorCode);
            System.assertEquals(0, [SELECT count() FROM Validation_Run__c WHERE Execution_Id__c = 'duplicate-bulk']);

            TelemetryEvidence eventOnly = TrackingOpsValidationTestFactory.evidence(implementation.Id, asset.Id, 'purchase_completed', null, null);
            TelemetryEvidenceProviderFactory.setTestProvider(new TrackingOpsValidationTestFactory.FakeProvider(new List<TelemetryEvidence>{eventOnly}));
            TrackingPlanValidator.ValidationRequest request = TrackingOpsValidationTestFactory.request(implementation.Id, true, 'response-evidence');
            request.windowStart = startAt; request.windowEnd = endAt;
            TrackingPlanValidator.ValidationResponse response = TrackingPlanValidator.validate(new List<TrackingPlanValidator.ValidationRequest>{request})[0];
            System.assertEquals('Test Only', response.telemetrySource); System.assertEquals(startAt, response.windowStart); System.assertEquals(endAt, response.windowEnd);
            System.assertEquals(1, response.findingIds.size()); System.assertEquals('Missing Property', response.findingTypes[0]);
            System.assertEquals('Critical', response.findingSeverities[0]); System.assert(response.findingEvidenceSummaries[0].contains('order_value'));
            System.assertEquals(String.valueOf(asset.Id), response.affectedAssetIds[0]); System.assertEquals('Web', response.affectedPlatforms[0]);
        }
    }

    private static void assertScopeMismatch(ValidationService.Evaluation candidate) {
        ValidationPersistenceService.PersistedResult result = ValidationPersistenceService.persist(new List<ValidationService.Evaluation>{candidate}).get('scope-key');
        System.assertEquals('EXECUTION_SCOPE_MISMATCH', result.errorCode);
        System.assertEquals(null, result.runId);
    }
    private static ValidationService.Evaluation evaluation(Id implementationId, Id assetId, String executionId, Datetime startAt, Datetime endAt, String source) {
        TrackingPlanValidator.ValidationRequest request = new TrackingPlanValidator.ValidationRequest();
        request.implementationId = implementationId; request.assetId = assetId; request.executionId = executionId; request.windowStart = startAt; request.windowEnd = endAt;
        ValidationService.Evaluation result = ValidationService.evaluate(new List<TrackingPlanValidator.ValidationRequest>{request}, new TrackingOpsValidationTestFactory.FakeProvider(new List<TelemetryEvidence>()))[0];
        result.telemetrySource = source; return result;
    }
    private static Validation_Run__c run(Id implementationId, Id assetId, String executionId, Datetime startAt, Datetime endAt) {
        return new Validation_Run__c(Name = 'Synthetic ' + executionId, Implementation__c = implementationId, Asset__c = assetId,
            Execution_Id__c = executionId, Started_At__c = startAt, Completed_At__c = endAt, Window_Start__c = startAt,
            Window_End__c = endAt, Coverage_Percent__c = 100, Duplicate_Rate__c = 0, Freshness_Minutes__c = 0,
            Overall_Status__c = 'Pass', Telemetry_Source__c = 'Test Only', Evidence_At__c = endAt,
            Scope_Fingerprint__c = TrackingScopeFingerprint.forImplementation(implementationId));
    }
    private static Task onboardingTask(Id implementationId, String sourceKey, String subject, String status) {
        return new Task(Subject = subject, Status = status, Priority = 'Normal', ActivityDate = Date.today(), WhatId = implementationId,
            Implementation__c = implementationId, TrackingOps_Task_Key__c = sourceKey + ':onboarding:' + subject);
    }
    private static void insertSystem(List<SObject> records) { Database.insert(records, true, AccessLevel.SYSTEM_MODE); }
    private static String errorMessages(Database.SaveResult result) {
        List<String> messages = new List<String>();
        for (Database.Error error : result.getErrors()) messages.add(error.getMessage());
        return String.join(messages, ' | ');
    }
}
