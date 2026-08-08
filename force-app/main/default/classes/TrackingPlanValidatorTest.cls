@IsTest
private class TrackingPlanValidatorTest {
    @IsTest static void completePassHasNoFindings() {
        Implementation__c implementation = TrackingOpsValidationTestFactory.implementationRecord(); Asset asset = TrackingOpsValidationTestFactory.assetRecord(implementation.Id);
        TrackingOpsValidationTestFactory.requirement(implementation.Id, asset.Id, 'purchase_completed', 'order_id', 'String', 'Critical');
        TelemetryEvidenceProviderFactory.setTestProvider(new TrackingOpsValidationTestFactory.FakeProvider(new List<TelemetryEvidence>{
            TrackingOpsValidationTestFactory.evidence(implementation.Id, asset.Id, 'purchase_completed', 'order_id', 'String')
        }));
        TrackingPlanValidator.ValidationResponse response = TrackingPlanValidator.validate(new List<TrackingPlanValidator.ValidationRequest>{TrackingOpsValidationTestFactory.request(implementation.Id, false, 'pass-1')})[0];
        System.assertEquals('Pass', response.overallStatus); System.assertEquals(100, response.readinessScore); System.assertEquals(true, response.ready); System.assertEquals(0, response.findingCount);
    }

    @IsTest static void missingEventAndAndroidMissingOrderValueAreBlocking() {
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

    @IsTest static void typeDuplicateAndStaleEvidenceFailDeterministically() {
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
        TrackingPlanValidator.ValidationResponse stale = TrackingPlanValidator.validate(new List<TrackingPlanValidator.ValidationRequest>{TrackingOpsValidationTestFactory.request(implementation.Id, false, 'stale')})[0];
        System.assertEquals('Fail', stale.overallStatus); System.assertEquals(0, stale.readinessScore); System.assertEquals(false, stale.ready);
    }

    @IsTest static void noEvidenceBulkAndIdempotentPersistenceAreSafe() {
        Implementation__c first = TrackingOpsValidationTestFactory.implementationRecord(); Implementation__c second = TrackingOpsValidationTestFactory.implementationRecord();
        Asset firstAsset = TrackingOpsValidationTestFactory.assetRecord(first.Id); Asset secondAsset = TrackingOpsValidationTestFactory.assetRecord(second.Id);
        TrackingOpsValidationTestFactory.requirement(first.Id, firstAsset.Id, 'page_view', null, null, 'High');
        TrackingOpsValidationTestFactory.requirement(second.Id, secondAsset.Id, 'page_view', null, null, 'High');
        TelemetryEvidence firstEvidence = TrackingOpsValidationTestFactory.evidence(first.Id, firstAsset.Id, 'page_view', null, null);
        TelemetryEvidenceProviderFactory.setTestProvider(new TrackingOpsValidationTestFactory.FakeProvider(new List<TelemetryEvidence>{firstEvidence}));
        List<TrackingPlanValidator.ValidationResponse> bulk = TrackingPlanValidator.validate(new List<TrackingPlanValidator.ValidationRequest>{
            TrackingOpsValidationTestFactory.request(first.Id, true, 'persist-once'), TrackingOpsValidationTestFactory.request(second.Id, false, 'no-evidence')
        });
        System.assertEquals('Pass', bulk[0].overallStatus); System.assertEquals('Insufficient Evidence', bulk[1].overallStatus);
        TrackingPlanValidator.ValidationResponse replay = TrackingPlanValidator.validate(new List<TrackingPlanValidator.ValidationRequest>{TrackingOpsValidationTestFactory.request(first.Id, true, 'persist-once')})[0];
        System.assertEquals(bulk[0].validationRunId, replay.validationRunId); System.assertEquals(1, [SELECT count() FROM Validation_Run__c WHERE Execution_Id__c = 'persist-once']);
        System.assertEquals(0, [SELECT count() FROM Validation_Finding__c WHERE Validation_Run__r.Execution_Id__c = 'persist-once']);
    }

    @IsTest static void invalidAndUnavailableProviderReturnHonestStructuredErrors() {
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

    @IsTest static void highDuplicateDoesNotIncreaseCoverageOrReadiness() {
        Implementation__c implementation = TrackingOpsValidationTestFactory.implementationRecord(); Asset asset = TrackingOpsValidationTestFactory.assetRecord(implementation.Id);
        TrackingOpsValidationTestFactory.requirement(implementation.Id, asset.Id, 'checkout_started', null, null, 'High');
        TelemetryEvidence evidence = TrackingOpsValidationTestFactory.evidence(implementation.Id, asset.Id, 'checkout_started', null, null); evidence.duplicateRate = 3;
        TelemetryEvidenceProviderFactory.setTestProvider(new TrackingOpsValidationTestFactory.FakeProvider(new List<TelemetryEvidence>{evidence}));
        TrackingPlanValidator.ValidationResponse response = TrackingPlanValidator.validate(new List<TrackingPlanValidator.ValidationRequest>{TrackingOpsValidationTestFactory.request(implementation.Id, false, 'duplicate-blocked')})[0];
        System.assertEquals('Fail', response.overallStatus); System.assertEquals(0, response.readinessScore); System.assertEquals(false, response.ready);
    }

    @IsTest static void coreFallbackUsesOnlyScopedProvenancedWindowedEvidence() {
        Implementation__c implementation = TrackingOpsValidationTestFactory.implementationRecord();
        Asset asset = TrackingOpsValidationTestFactory.assetRecord(implementation.Id);
        TrackingOpsValidationTestFactory.requirement(implementation.Id, asset.Id, 'page_view', null, null, 'High');
        Observed_Telemetry__c observed = new Observed_Telemetry__c(Name='Synthetic fallback page view', Implementation__c=implementation.Id, Asset__c=asset.Id,
            Event_Name__c='page_view', Observed_Count__c=10, Last_Seen_At__c=System.now(), Duplicate_Rate__c=0,
            Valid_Property_Rate__c=100, Provider__c='CoreFallback', Provenance__c='Synthetic test fixture',
            External_Evidence_Id__c='core-evidence-1');
        observed.Evidence_Hash__c = CoreTelemetryProvider.evidenceHash(observed);
        insert observed;
        TelemetryEvidenceProviderFactory.clearTestProvider();
        TrackingPlanValidator.ValidationResponse response=TrackingPlanValidator.validate(new List<TrackingPlanValidator.ValidationRequest>{TrackingOpsValidationTestFactory.request(implementation.Id,false,'core-fallback')})[0];
        System.assertEquals('Pass',response.overallStatus);
    }

    @IsTest static void coreFallbackRejectsTamperedAndOutsideWindowEvidence() {
        Implementation__c implementation = TrackingOpsValidationTestFactory.implementationRecord();
        Asset asset = TrackingOpsValidationTestFactory.assetRecord(implementation.Id);
        TrackingOpsValidationTestFactory.requirement(implementation.Id, asset.Id, 'page_view', null, null, 'High');
        Observed_Telemetry__c tampered = new Observed_Telemetry__c(Name='Tampered synthetic fallback', Implementation__c=implementation.Id, Asset__c=asset.Id,
            Event_Name__c='page_view', Observed_Count__c=1, Last_Seen_At__c=System.now(), Duplicate_Rate__c=0, Valid_Property_Rate__c=100,
            Provider__c='CoreFallback', Provenance__c='Synthetic test fixture', Evidence_Hash__c='not-a-valid-hash', External_Evidence_Id__c='tampered-'+Test.getRunId());
        Observed_Telemetry__c outsideWindow = new Observed_Telemetry__c(Name='Outside-window synthetic fallback', Implementation__c=implementation.Id, Asset__c=asset.Id,
            Event_Name__c='page_view', Observed_Count__c=1, Last_Seen_At__c=System.now().addHours(-2), Duplicate_Rate__c=0, Valid_Property_Rate__c=100,
            Provider__c='CoreFallback', Provenance__c='Synthetic test fixture', External_Evidence_Id__c='outside-'+Test.getRunId());
        outsideWindow.Evidence_Hash__c = CoreTelemetryProvider.evidenceHash(outsideWindow);
        insert new List<Observed_Telemetry__c>{tampered, outsideWindow};
        TelemetryEvidenceProviderFactory.clearTestProvider();
        TrackingPlanValidator.ValidationResponse response = TrackingPlanValidator.validate(new List<TrackingPlanValidator.ValidationRequest>{TrackingOpsValidationTestFactory.request(implementation.Id, false, 'tampered-core')})[0];
        System.assertEquals('Insufficient Evidence', response.overallStatus);
    }

    @IsTest static void persistenceStoresEvidenceAuthorityAndReconcilesCorrectedFinding() {
        Implementation__c implementation = TrackingOpsValidationTestFactory.implementationRecord(); Asset asset = TrackingOpsValidationTestFactory.assetRecord(implementation.Id);
        TrackingOpsValidationTestFactory.requirement(implementation.Id, asset.Id, 'checkout_started', null, null, 'High');
        TelemetryEvidence duplicate = TrackingOpsValidationTestFactory.evidence(implementation.Id, asset.Id, 'checkout_started', null, null); duplicate.duplicateRate = 3; duplicate.externalEvidenceId = 'provider-defect-1';
        TelemetryEvidenceProviderFactory.setTestProvider(new TrackingOpsValidationTestFactory.FakeProvider(new List<TelemetryEvidence>{duplicate}));
        TrackingPlanValidator.validate(new List<TrackingPlanValidator.ValidationRequest>{TrackingOpsValidationTestFactory.request(implementation.Id, true, 'authoritative-defect')});
        duplicate.duplicateRate = 0; duplicate.lastSeenAt = System.now(); duplicate.externalEvidenceId = 'provider-corrected-2';
        TelemetryEvidenceProviderFactory.setTestProvider(new TrackingOpsValidationTestFactory.FakeProvider(new List<TelemetryEvidence>{duplicate}));
        TrackingPlanValidator.validate(new List<TrackingPlanValidator.ValidationRequest>{TrackingOpsValidationTestFactory.request(implementation.Id, true, 'authoritative-corrected')});
        Implementation__c stored = [SELECT Latest_Validation_Status__c, Latest_Validation_Run__c, Latest_Evidence_At__c, Open_Blocking_Findings__c, Critical_Findings__c FROM Implementation__c WHERE Id = :implementation.Id];
        System.assertEquals('Pass', stored.Latest_Validation_Status__c); System.assertNotEquals(null, stored.Latest_Validation_Run__c); System.assertNotEquals(null, stored.Latest_Evidence_At__c); System.assertEquals(0, stored.Open_Blocking_Findings__c); System.assertEquals(0, stored.Critical_Findings__c);
        System.assertEquals(1, [SELECT count() FROM Validation_Finding__c WHERE Implementation__c = :implementation.Id AND Type__c = 'Duplicate Spike' AND Status__c = 'Resolved']);
        Validation_Run__c latest = [SELECT Telemetry_Source__c, Evidence_At__c, External_Evidence_Ids__c FROM Validation_Run__c WHERE Id = :stored.Latest_Validation_Run__c];
        System.assertEquals('Test Only', latest.Telemetry_Source__c); System.assertNotEquals(null, latest.Evidence_At__c); System.assertEquals('provider-corrected-2', latest.External_Evidence_Ids__c);
    }

    @IsTest static void wrongAssetCrossAssetAndNoEvidenceSourceAreSafe() {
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
