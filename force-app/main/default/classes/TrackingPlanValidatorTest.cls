@IsTest
private class TrackingPlanValidatorTest {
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

    @IsTest static void completePassHasNoFindings() {
        System.runAs(trackingOpsAdmin()) {
        Implementation__c implementation = TrackingOpsValidationTestFactory.implementationRecord(); Asset asset = TrackingOpsValidationTestFactory.assetRecord(implementation.Id);
        TrackingOpsValidationTestFactory.requirement(implementation.Id, asset.Id, 'purchase_completed', 'order_id', 'String', 'Critical');
        TelemetryEvidenceProviderFactory.setTestProvider(new TrackingOpsValidationTestFactory.FakeProvider(new List<TelemetryEvidence>{
            TrackingOpsValidationTestFactory.evidence(implementation.Id, asset.Id, 'purchase_completed', 'order_id', 'String')
        }));
        TrackingPlanValidator.ValidationResponse response = TrackingPlanValidator.validate(new List<TrackingPlanValidator.ValidationRequest>{TrackingOpsValidationTestFactory.request(implementation.Id, false, 'pass-1')})[0];
        System.assertEquals('Pass', response.overallStatus); System.assertEquals(100, response.readinessScore); System.assertEquals(true, response.ready); System.assertEquals(0, response.findingCount);
        System.assertEquals(false, response.persistenceRequested); System.assertEquals(false, response.persistedAuthoritative, 'A non-persisted response is an explicitly non-authoritative preview.');
        }
    }

    @IsTest static void missingEventAndAndroidMissingOrderValueAreBlocking() {
        System.runAs(trackingOpsAdmin()) {
        Implementation__c implementation = TrackingOpsValidationTestFactory.implementationRecord(); Asset android = TrackingOpsValidationTestFactory.assetRecord(implementation.Id);
        TrackingOpsValidationTestFactory.requirement(implementation.Id, android.Id, 'purchase_completed', 'order_value', 'Decimal', 'Critical');
        TelemetryEvidence eventOnly = TrackingOpsValidationTestFactory.evidence(implementation.Id, android.Id, 'purchase_completed', null, null);
        TelemetryEvidenceProviderFactory.setTestProvider(new TrackingOpsValidationTestFactory.FakeProvider(new List<TelemetryEvidence>{eventOnly}));
        TrackingPlanValidator.ValidationResponse propertyResponse = TrackingPlanValidator.validate(new List<TrackingPlanValidator.ValidationRequest>{TrackingOpsValidationTestFactory.request(implementation.Id, false, 'android-missing')})[0];
        System.assertEquals('Fail', propertyResponse.overallStatus); System.assertEquals(1, propertyResponse.criticalFindings);
        System.assertEquals('Missing Property', ValidationService.evaluate(new List<TrackingPlanValidator.ValidationRequest>{TrackingOpsValidationTestFactory.request(implementation.Id, false, 'inspect')}, new TrackingOpsValidationTestFactory.FakeProvider(new List<TelemetryEvidence>{eventOnly}))[0].findings[0].type);

        Implementation__c second = TrackingOpsValidationTestFactory.implementationRecord(); Asset secondAsset = TrackingOpsValidationTestFactory.assetRecord(second.Id);
        TrackingOpsValidationTestFactory.requirement(second.Id, secondAsset.Id, 'page_view', null, null, 'High');
        TelemetryEvidence unrelated = TrackingOpsValidationTestFactory.evidence(second.Id, secondAsset.Id, 'unrelated_event', null, null);
        TelemetryEvidenceProviderFactory.setTestProvider(new TrackingOpsValidationTestFactory.FakeProvider(new List<TelemetryEvidence>{unrelated}));
        TrackingPlanValidator.ValidationResponse missingEvent = TrackingPlanValidator.validate(new List<TrackingPlanValidator.ValidationRequest>{TrackingOpsValidationTestFactory.request(second.Id, false, 'event-missing')})[0];
        System.assertEquals('Fail', missingEvent.overallStatus); System.assertEquals(false, missingEvent.ready);
        }
    }

    @IsTest static void typeDuplicateAndStaleEvidenceFailDeterministically() {
        System.runAs(trackingOpsAdmin()) {
        Implementation__c implementation = TrackingOpsValidationTestFactory.implementationRecord(); Asset asset = TrackingOpsValidationTestFactory.assetRecord(implementation.Id);
        TrackingOpsValidationTestFactory.requirement(implementation.Id, asset.Id, 'checkout_started', null, null, 'High');
        TrackingOpsValidationTestFactory.requirement(implementation.Id, asset.Id, 'purchase_completed', 'order_value', 'Decimal', 'Critical');
        TelemetryEvidence duplicate = TrackingOpsValidationTestFactory.evidence(implementation.Id, asset.Id, 'checkout_started', null, null); duplicate.duplicateRate = 3;
        TelemetryEvidence wrongType = TrackingOpsValidationTestFactory.evidence(implementation.Id, asset.Id, 'purchase_completed', 'order_value', 'String');
        TelemetryEvidenceProviderFactory.setTestProvider(new TrackingOpsValidationTestFactory.FakeProvider(new List<TelemetryEvidence>{duplicate, wrongType}));
        ValidationService.Evaluation evaluation = ValidationService.evaluate(new List<TrackingPlanValidator.ValidationRequest>{TrackingOpsValidationTestFactory.request(implementation.Id, false, 'two-defects')}, TelemetryEvidenceProviderFactory.getProvider())[0];
        Set<String> findingTypes = new Set<String>();
        for (ValidationService.FindingDraft finding : evaluation.findings) findingTypes.add(finding.type);
        System.assertEquals('Fail', evaluation.overallStatus); System.assertEquals(2, evaluation.findings.size());
        System.assertEquals(true, findingTypes.contains('Duplicate Spike')); System.assertEquals(true, findingTypes.contains('Type Mismatch'));

        duplicate.duplicateRate = 0; duplicate.lastSeenAt = System.now().addHours(-25); wrongType.dataType = 'Decimal';
        TelemetryEvidenceProviderFactory.setTestProvider(new TrackingOpsValidationTestFactory.FakeProvider(new List<TelemetryEvidence>{duplicate, wrongType}));
        TrackingPlanValidator.ValidationResponse stale = TrackingPlanValidator.validate(new List<TrackingPlanValidator.ValidationRequest>{TrackingOpsValidationTestFactory.request(implementation.Id, true, 'stale')})[0];
        System.assertEquals('Fail', stale.overallStatus); System.assertEquals(0, stale.readinessScore); System.assertEquals(false, stale.ready);
        System.assertNotEquals(null, stale.validationRunId);
        System.assertEquals(0, [SELECT Readiness_Score__c FROM Implementation__c WHERE Id = :implementation.Id].Readiness_Score__c);
        }
    }

    @IsTest static void noEvidenceBulkAndIdempotentPersistenceAreSafe() {
        System.runAs(trackingOpsAdmin()) {
        Implementation__c first = TrackingOpsValidationTestFactory.implementationRecord(); Implementation__c second = TrackingOpsValidationTestFactory.implementationRecord();
        Asset firstAsset = TrackingOpsValidationTestFactory.assetRecord(first.Id); Asset secondAsset = TrackingOpsValidationTestFactory.assetRecord(second.Id);
        TrackingOpsValidationTestFactory.requirement(first.Id, firstAsset.Id, 'page_view', null, null, 'High');
        TrackingOpsValidationTestFactory.requirement(second.Id, secondAsset.Id, 'page_view', null, null, 'High');
        TelemetryEvidence firstEvidence = TrackingOpsValidationTestFactory.evidence(first.Id, firstAsset.Id, 'page_view', null, null);
        TelemetryEvidenceProviderFactory.setTestProvider(new TrackingOpsValidationTestFactory.FakeProvider(new List<TelemetryEvidence>{firstEvidence}));
        TrackingPlanValidator.ValidationRequest firstRequest = TrackingOpsValidationTestFactory.request(first.Id, true, 'persist-once');
        TrackingPlanValidator.ValidationRequest secondRequest = TrackingOpsValidationTestFactory.request(second.Id, false, 'no-evidence');
        List<TrackingPlanValidator.ValidationResponse> responses = TrackingPlanValidator.validate(new List<TrackingPlanValidator.ValidationRequest>{firstRequest, secondRequest});
        System.assertEquals('Pass', responses[0].overallStatus); System.assertEquals('Insufficient Evidence', responses[1].overallStatus);
        TrackingPlanValidator.ValidationRequest replayRequest = TrackingOpsValidationTestFactory.request(first.Id, true, 'persist-once');
        replayRequest.windowStart = firstRequest.windowStart; replayRequest.windowEnd = firstRequest.windowEnd;
        TrackingPlanValidator.ValidationResponse replay = TrackingPlanValidator.validate(new List<TrackingPlanValidator.ValidationRequest>{replayRequest})[0];
        System.assertNotEquals(null, responses[0].validationRunId); System.assertEquals(true, responses[0].persistedAuthoritative);
        System.assertEquals(responses[0].validationRunId, replay.validationRunId); System.assertEquals(1, [SELECT count() FROM Validation_Run__c WHERE Execution_Id__c = 'persist-once']);
        System.assertEquals(0, [SELECT count() FROM Validation_Finding__c WHERE Validation_Run__r.Execution_Id__c = 'persist-once']);
        }
    }

    @IsTest static void invalidAndUnavailableProviderReturnHonestStructuredErrors() {
        System.runAs(trackingOpsAdmin()) {
        TrackingPlanValidator.ValidationRequest invalid = new TrackingPlanValidator.ValidationRequest(); invalid.persistResults = false;
        TelemetryEvidenceProviderFactory.setTestProvider(new TrackingOpsValidationTestFactory.FakeProvider(new List<TelemetryEvidence>()));
        TrackingPlanValidator.ValidationResponse invalidResponse = TrackingPlanValidator.validate(new List<TrackingPlanValidator.ValidationRequest>{invalid})[0];
        System.assertEquals('INVALID_INPUT', invalidResponse.errorCode); System.assertEquals('Insufficient Evidence', invalidResponse.overallStatus);
        TelemetryEvidenceProviderFactory.clearTestProvider();
        Implementation__c implementation = TrackingOpsValidationTestFactory.implementationRecord();
        TrackingPlanValidator.ValidationRequest valid = new TrackingPlanValidator.ValidationRequest(); valid.implementationId = implementation.Id;
        TrackingPlanValidator.ValidationResponse unavailable = TrackingPlanValidator.validate(new List<TrackingPlanValidator.ValidationRequest>{valid})[0];
        System.assertEquals('Insufficient Evidence', unavailable.overallStatus); System.assertEquals(false, unavailable.ready);
        }
    }

    @IsTest static void highDuplicateDoesNotIncreaseCoverageOrReadiness() {
        System.runAs(trackingOpsAdmin()) {
        Implementation__c implementation = TrackingOpsValidationTestFactory.implementationRecord(); Asset asset = TrackingOpsValidationTestFactory.assetRecord(implementation.Id);
        TrackingOpsValidationTestFactory.requirement(implementation.Id, asset.Id, 'checkout_started', null, null, 'High');
        TelemetryEvidence evidence = TrackingOpsValidationTestFactory.evidence(implementation.Id, asset.Id, 'checkout_started', null, null); evidence.duplicateRate = 3;
        TelemetryEvidenceProviderFactory.setTestProvider(new TrackingOpsValidationTestFactory.FakeProvider(new List<TelemetryEvidence>{evidence}));
        TrackingPlanValidator.ValidationResponse response = TrackingPlanValidator.validate(new List<TrackingPlanValidator.ValidationRequest>{TrackingOpsValidationTestFactory.request(implementation.Id, false, 'duplicate-blocked')})[0];
        System.assertEquals('Fail', response.overallStatus); System.assertEquals(0, response.readinessScore); System.assertEquals(false, response.ready);
        }
    }

    @IsTest static void coreFallbackUsesOnlyScopedProvenancedWindowedEvidence() {
        System.runAs(trackingOpsAdmin()) {
        Implementation__c implementation = TrackingOpsValidationTestFactory.implementationRecord();
        Asset asset = TrackingOpsValidationTestFactory.assetRecord(implementation.Id);
        TrackingOpsValidationTestFactory.requirement(implementation.Id, asset.Id, 'page_view', null, null, 'High');
        Observed_Telemetry__c observed = new Observed_Telemetry__c(Name='Synthetic fallback page view', Implementation__c=implementation.Id, Asset__c=asset.Id,
            Event_Name__c='page_view', Observed_Count__c=10, Last_Seen_At__c=System.now(), Duplicate_Rate__c=0,
            Valid_Property_Rate__c=100, Provider__c='CoreFallback', Provenance__c='Synthetic test fixture',
            External_Evidence_Id__c='core-evidence-1');
        observed.Evidence_Hash__c = CoreTelemetryProvider.evidenceHash(observed);
        TrackingOpsValidationTestFactory.insertTestOnly(new List<SObject>{observed});
        TelemetryEvidenceProviderFactory.clearTestProvider();
        TrackingPlanValidator.ValidationResponse response=TrackingPlanValidator.validate(new List<TrackingPlanValidator.ValidationRequest>{TrackingOpsValidationTestFactory.request(implementation.Id,false,'core-fallback')})[0];
        System.assertEquals('Pass',response.overallStatus);
        }
    }

    @IsTest static void coreFallbackRejectsTamperedAndOutsideWindowEvidence() {
        System.runAs(trackingOpsAdmin()) {
        Implementation__c implementation = TrackingOpsValidationTestFactory.implementationRecord();
        Asset asset = TrackingOpsValidationTestFactory.assetRecord(implementation.Id);
        TrackingOpsValidationTestFactory.requirement(implementation.Id, asset.Id, 'page_view', null, null, 'High');
        Observed_Telemetry__c tampered = new Observed_Telemetry__c(Name='Tampered synthetic fallback', Implementation__c=implementation.Id, Asset__c=asset.Id,
            Event_Name__c='page_view', Observed_Count__c=1, Last_Seen_At__c=System.now(), Duplicate_Rate__c=0, Valid_Property_Rate__c=100,
            Provider__c='CoreFallback', Provenance__c='Synthetic test fixture', Evidence_Hash__c='not-a-valid-hash', External_Evidence_Id__c='tampered-1');
        Observed_Telemetry__c outsideWindow = new Observed_Telemetry__c(Name='Outside-window synthetic fallback', Implementation__c=implementation.Id, Asset__c=asset.Id,
            Event_Name__c='page_view', Observed_Count__c=1, Last_Seen_At__c=System.now().addHours(-2), Duplicate_Rate__c=0, Valid_Property_Rate__c=100,
            Provider__c='CoreFallback', Provenance__c='Synthetic test fixture', External_Evidence_Id__c='outside-1');
        outsideWindow.Evidence_Hash__c = CoreTelemetryProvider.evidenceHash(outsideWindow);
        TrackingOpsValidationTestFactory.insertTestOnly(new List<SObject>{tampered, outsideWindow});
        TelemetryEvidenceProviderFactory.clearTestProvider();
        TrackingPlanValidator.ValidationResponse response = TrackingPlanValidator.validate(new List<TrackingPlanValidator.ValidationRequest>{TrackingOpsValidationTestFactory.request(implementation.Id, false, 'tampered-core')})[0];
        System.assertEquals('Insufficient Evidence', response.overallStatus);
        }
    }

    @IsTest static void persistenceStoresEvidenceAuthorityAndReconcilesCorrectedFinding() {
        System.runAs(trackingOpsAdmin()) {
        Implementation__c implementation = TrackingOpsValidationTestFactory.implementationRecord(); Asset asset = TrackingOpsValidationTestFactory.assetRecord(implementation.Id);
        Database.update(new List<SObject>{new Implementation__c(Id = implementation.Id, Health__c = 'Blocked')}, true, AccessLevel.SYSTEM_MODE);
        TrackingOpsValidationTestFactory.requirement(implementation.Id, asset.Id, 'checkout_started', null, null, 'High');
        TelemetryEvidence duplicate = TrackingOpsValidationTestFactory.evidence(implementation.Id, asset.Id, 'checkout_started', null, null); duplicate.duplicateRate = 3; duplicate.externalEvidenceId = 'provider-defect-1';
        TelemetryEvidenceProviderFactory.setTestProvider(new TrackingOpsValidationTestFactory.FakeProvider(new List<TelemetryEvidence>{duplicate}));
        TrackingPlanValidator.ValidationResponse initial = TrackingPlanValidator.validate(new List<TrackingPlanValidator.ValidationRequest>{TrackingOpsValidationTestFactory.request(implementation.Id, true, 'authoritative-defect')})[0];
        duplicate.duplicateRate = 0; duplicate.lastSeenAt = System.now(); duplicate.externalEvidenceId = 'provider-corrected-2';
        TelemetryEvidenceProviderFactory.setTestProvider(new TrackingOpsValidationTestFactory.FakeProvider(new List<TelemetryEvidence>{duplicate}));
        TrackingPlanValidator.ValidationResponse corrected = TrackingPlanValidator.validate(new List<TrackingPlanValidator.ValidationRequest>{TrackingOpsValidationTestFactory.request(implementation.Id, true, 'authoritative-corrected')})[0];
        Implementation__c stored = [SELECT Latest_Validation_Status__c, Latest_Validation_Run__c, Latest_Evidence_At__c, Open_Blocking_Findings__c, Critical_Findings__c, Readiness_Score__c, Health__c FROM Implementation__c WHERE Id = :implementation.Id];
        System.assertNotEquals(null, initial.validationRunId); System.assertNotEquals(null, corrected.validationRunId);
        System.assertEquals('Pass', stored.Latest_Validation_Status__c); System.assertEquals(corrected.validationRunId, stored.Latest_Validation_Run__c); System.assertNotEquals(null, stored.Latest_Evidence_At__c); System.assertEquals(100, stored.Readiness_Score__c); System.assertEquals(0, stored.Open_Blocking_Findings__c); System.assertEquals(0, stored.Critical_Findings__c); System.assertEquals('On Track', stored.Health__c, 'A corrected authoritative Pass must reconcile previously blocked health.');
        System.assertEquals(1, [SELECT count() FROM Validation_Finding__c WHERE Implementation__c = :implementation.Id AND Type__c = 'Duplicate Spike' AND Status__c = 'Resolved']);
        Validation_Run__c latest = [SELECT Telemetry_Source__c, Evidence_At__c, External_Evidence_Ids__c FROM Validation_Run__c WHERE Id = :stored.Latest_Validation_Run__c];
        System.assertEquals('Test Only', latest.Telemetry_Source__c); System.assertNotEquals(null, latest.Evidence_At__c); System.assertEquals('provider-corrected-2', latest.External_Evidence_Ids__c);
        }
    }

    @IsTest static void requestedPersistenceFailureCannotReturnAuthoritativeReady() {
        System.runAs(trackingOpsAdmin()) {
            Implementation__c implementation = TrackingOpsValidationTestFactory.implementationRecord();
            Asset asset = TrackingOpsValidationTestFactory.assetRecord(implementation.Id);
            TrackingOpsValidationTestFactory.requirement(implementation.Id, asset.Id, 'page_view', null, null, 'High');
            TelemetryEvidence evidence = TrackingOpsValidationTestFactory.evidence(implementation.Id, asset.Id, 'page_view', null, null);
            TelemetryEvidenceProviderFactory.setTestProvider(new TrackingOpsValidationTestFactory.FakeProvider(new List<TelemetryEvidence>{evidence}));
            TrackingPlanValidator.ValidationRequest committed = TrackingOpsValidationTestFactory.request(implementation.Id, true, 'persistence-scope');
            TrackingPlanValidator.ValidationResponse first = TrackingPlanValidator.validate(new List<TrackingPlanValidator.ValidationRequest>{committed})[0];
            System.assertEquals(true, first.persistedAuthoritative);
            TrackingPlanValidator.ValidationRequest conflicting = TrackingOpsValidationTestFactory.request(implementation.Id, true, 'persistence-scope');
            conflicting.windowStart = committed.windowStart.addMinutes(-5); conflicting.windowEnd = committed.windowEnd;
            TrackingPlanValidator.ValidationResponse failed = TrackingPlanValidator.validate(new List<TrackingPlanValidator.ValidationRequest>{conflicting})[0];
            System.assertEquals('Insufficient Evidence', failed.overallStatus);
            System.assertEquals(false, failed.ready);
            System.assertEquals(false, failed.persistedAuthoritative);
            System.assertEquals('EXECUTION_SCOPE_MISMATCH', failed.errorCode);
            System.assertEquals(null, failed.readinessScore);
        }
    }

    @IsTest static void futureEvidenceAndFutureWindowFailClosed() {
        System.runAs(trackingOpsAdmin()) {
            Implementation__c implementation = TrackingOpsValidationTestFactory.implementationRecord();
            Asset asset = TrackingOpsValidationTestFactory.assetRecord(implementation.Id);
            TrackingOpsValidationTestFactory.requirement(implementation.Id, asset.Id, 'page_view', null, null, 'High');
            TelemetryEvidence future = TrackingOpsValidationTestFactory.evidence(implementation.Id, asset.Id, 'page_view', null, null);
            future.lastSeenAt = System.now().addMinutes(6);
            TelemetryEvidenceProviderFactory.setTestProvider(new TrackingOpsValidationTestFactory.FakeProvider(new List<TelemetryEvidence>{future}));
            TrackingPlanValidator.ValidationResponse evidenceResponse = TrackingPlanValidator.validate(new List<TrackingPlanValidator.ValidationRequest>{TrackingOpsValidationTestFactory.request(implementation.Id, true, 'future-evidence')})[0];
            System.assertEquals('Insufficient Evidence', evidenceResponse.overallStatus);
            System.assertEquals(false, evidenceResponse.ready);
            TrackingPlanValidator.ValidationRequest futureWindow = TrackingOpsValidationTestFactory.request(implementation.Id, false, 'future-window');
            futureWindow.windowEnd = System.now().addMinutes(6);
            TrackingPlanValidator.ValidationResponse windowResponse = TrackingPlanValidator.validate(new List<TrackingPlanValidator.ValidationRequest>{futureWindow})[0];
            System.assertEquals('Insufficient Evidence', windowResponse.overallStatus);
            System.assertEquals(false, windowResponse.ready);
        }
    }

    @IsTest static void persistedFingerprintChangesWithApprovedScopeAndRestoresOnRevalidation() {
        System.runAs(trackingOpsAdmin()) {
            Implementation__c implementation = TrackingOpsValidationTestFactory.implementationRecord();
            Asset asset = TrackingOpsValidationTestFactory.assetRecord(implementation.Id);
            TrackingOpsValidationTestFactory.requirement(implementation.Id, asset.Id, 'page_view', null, null, 'High');
            TelemetryEvidence evidence = TrackingOpsValidationTestFactory.evidence(implementation.Id, asset.Id, 'page_view', null, null);
            TelemetryEvidenceProviderFactory.setTestProvider(new TrackingOpsValidationTestFactory.FakeProvider(new List<TelemetryEvidence>{evidence}));
            TrackingPlanValidator.ValidationResponse first = TrackingPlanValidator.validate(new List<TrackingPlanValidator.ValidationRequest>{TrackingOpsValidationTestFactory.request(implementation.Id, true, 'fingerprint-first')})[0];
            Validation_Run__c initial = [SELECT Scope_Fingerprint__c FROM Validation_Run__c WHERE Id = :first.validationRunId];
            System.assert(TrackingScopeFingerprint.matchesCurrent(implementation.Id, initial.Scope_Fingerprint__c));
            TrackingOpsValidationTestFactory.requirement(implementation.Id, asset.Id, 'product_viewed', null, null, 'High');
            System.assertEquals(false, TrackingScopeFingerprint.matchesCurrent(implementation.Id, initial.Scope_Fingerprint__c));
            TelemetryEvidence product = TrackingOpsValidationTestFactory.evidence(implementation.Id, asset.Id, 'product_viewed', null, null);
            TelemetryEvidenceProviderFactory.setTestProvider(new TrackingOpsValidationTestFactory.FakeProvider(new List<TelemetryEvidence>{evidence, product}));
            TrackingPlanValidator.ValidationResponse revalidated = TrackingPlanValidator.validate(new List<TrackingPlanValidator.ValidationRequest>{TrackingOpsValidationTestFactory.request(implementation.Id, true, 'fingerprint-second')})[0];
            Validation_Run__c current = [SELECT Scope_Fingerprint__c FROM Validation_Run__c WHERE Id = :revalidated.validationRunId];
            System.assertNotEquals(initial.Scope_Fingerprint__c, current.Scope_Fingerprint__c);
            System.assert(TrackingScopeFingerprint.matchesCurrent(implementation.Id, current.Scope_Fingerprint__c));
        }
    }

    @IsTest static void wrongAssetCrossAssetAndNoEvidenceSourceAreSafe() {
        System.runAs(trackingOpsAdmin()) {
        Implementation__c first = TrackingOpsValidationTestFactory.implementationRecord(); Implementation__c second = TrackingOpsValidationTestFactory.implementationRecord();
        Asset firstAsset = TrackingOpsValidationTestFactory.assetRecord(first.Id); Asset secondAsset = TrackingOpsValidationTestFactory.assetRecord(second.Id);
        TrackingOpsValidationTestFactory.requirement(first.Id, firstAsset.Id, 'page_view', null, null, 'High');
        TrackingPlanValidator.ValidationRequest wrongAsset = TrackingOpsValidationTestFactory.request(first.Id, false, 'wrong-asset'); wrongAsset.assetId = secondAsset.Id;
        TelemetryEvidenceProviderFactory.setTestProvider(new TrackingOpsValidationTestFactory.FakeProvider(new List<TelemetryEvidence>()));
        TrackingPlanValidator.ValidationResponse invalid = TrackingPlanValidator.validate(new List<TrackingPlanValidator.ValidationRequest>{wrongAsset})[0];
        System.assertEquals('ASSET_SCOPE_INVALID', invalid.errorCode);
        TelemetryEvidence crossAsset = TrackingOpsValidationTestFactory.evidence(first.Id, secondAsset.Id, 'page_view', null, null);
        TelemetryEvidenceProviderFactory.setTestProvider(new TrackingOpsValidationTestFactory.FakeProvider(new List<TelemetryEvidence>{crossAsset}));
        TrackingPlanValidator.ValidationResponse cross = TrackingPlanValidator.validate(new List<TrackingPlanValidator.ValidationRequest>{TrackingOpsValidationTestFactory.request(first.Id, false, 'cross-asset')})[0];
        System.assertEquals('Insufficient Evidence', cross.overallStatus); System.assertEquals(false, cross.ready);
        TelemetryEvidenceProviderFactory.setTestProvider(new TrackingOpsValidationTestFactory.FakeProvider(new List<TelemetryEvidence>()));
        TrackingPlanValidator.validate(new List<TrackingPlanValidator.ValidationRequest>{TrackingOpsValidationTestFactory.request(first.Id, true, 'no-source')});
        Validation_Run__c noSource = [SELECT Telemetry_Source__c FROM Validation_Run__c WHERE Execution_Id__c = 'no-source'];
        System.assertEquals('Unavailable', noSource.Telemetry_Source__c); System.assertNotEquals('Data 360', noSource.Telemetry_Source__c);
        }
    }

    @IsTest static void twoHundredRequestsUseOneBulkPlatformLookup() {
        System.runAs(trackingOpsAdmin()) {
            Implementation__c implementation = TrackingOpsValidationTestFactory.implementationRecord();
            Asset asset = TrackingOpsValidationTestFactory.assetRecord(implementation.Id);
            TrackingOpsValidationTestFactory.requirement(implementation.Id, asset.Id, 'purchase_completed', 'order_value', 'Decimal', 'Critical');
            TelemetryEvidence eventOnly = TrackingOpsValidationTestFactory.evidence(implementation.Id, asset.Id, 'purchase_completed', null, null);
            List<TrackingPlanValidator.ValidationRequest> requests = new List<TrackingPlanValidator.ValidationRequest>();
            for (Integer index = 0; index < 200; index++) {
                requests.add(TrackingOpsValidationTestFactory.request(implementation.Id, false, 'bulk-platform-' + index));
                requests[index].assetId = asset.Id;
            }
            TelemetryEvidenceProviderFactory.setTestProvider(new TrackingOpsValidationTestFactory.FakeProvider(new List<TelemetryEvidence>{eventOnly}));
            Integer queriesBefore = Limits.getQueries();
            List<TrackingPlanValidator.ValidationResponse> responses = TrackingPlanValidator.validate(requests);
            Integer queriesUsed = Limits.getQueries() - queriesBefore;
            System.assertEquals(200, responses.size());
            System.assert(queriesUsed < 10, 'Bulk validation must not query Asset once per response. Queries used: ' + queriesUsed);
            System.assertEquals('Missing Property', responses[199].findingTypes[0]);
            System.assertEquals('Web', responses[199].affectedPlatforms[0]);
        }
    }
}
