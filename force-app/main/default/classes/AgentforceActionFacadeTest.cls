@IsTest
private class AgentforceActionFacadeTest {
    private static Integer sequence = 0;
    private static final String ROOT_NOT_VISIBLE = 'IMPLEMENTATION_NOT_FOUND';

    @TestSetup static void users() {
        Map<String, Id> permissionSets = new Map<String, Id>();
        for (PermissionSet item : [SELECT Id, Name FROM PermissionSet WHERE Name IN ('TrackingOps_Admin', 'TrackingOps_Agent_User')]) permissionSets.put(item.Name, item.Id);
        User admin = userFor('afsafe', 'Agentforce Admin');
        User agent = userFor('afread', 'Agentforce Read Only');
        agent.ProfileId = [SELECT Id FROM Profile WHERE Name = 'Minimum Access - Salesforce' LIMIT 1].Id;
        Database.insert(new List<User>{admin, agent}, true, AccessLevel.SYSTEM_MODE);
        Database.insert(new List<PermissionSetAssignment>{
            new PermissionSetAssignment(AssigneeId=admin.Id, PermissionSetId=permissionSets.get('TrackingOps_Admin')),
            new PermissionSetAssignment(AssigneeId=agent.Id, PermissionSetId=permissionSets.get('TrackingOps_Agent_User'))
        }, true, AccessLevel.SYSTEM_MODE);
        Group runtimeGroup = new Group(Name='TrackingOps Agent Runtime Test', DeveloperName='TrackingOps_Agent_Runtime_Test', Type='Regular');
        Database.insert(runtimeGroup, true, AccessLevel.SYSTEM_MODE);
        Database.insert(new GroupMember(GroupId=runtimeGroup.Id, UserOrGroupId=agent.Id), true, AccessLevel.SYSTEM_MODE);
    }

    @IsTest static void sharedRootAuthorizesExactIdOrTelemetryKeyAndBrokersBoundedGraphWithoutDml() {
        ReadContext context;
        Integer runsBefore;
        Integer findingsBefore;
        System.runAs(adminUser()) {
            context = readContext('LumenCasa Implementation', 'LCI-FY27-IMPLEMENTATION', 'LumenCasa Italia Synthetic', false, false);
            grantRead(context.implementationId, runtimeGroup().Id);
            runsBefore = [SELECT COUNT() FROM Validation_Run__c];
            findingsBefore = [SELECT COUNT() FROM Validation_Finding__c];
        }
        System.runAs(agentUser()) {
            List<AgentforceTrackingReadinessAction.Request> requests = new List<AgentforceTrackingReadinessAction.Request>{
                readinessRequest(context.implementationId), readinessRequest(context.telemetryKey)
            };
            Integer dmlBefore = Limits.getDmlStatements();
            List<AgentforceTrackingReadinessAction.Response> responses = AgentforceTrackingReadinessAction.run(requests);

            System.assertEquals(2, responses.size());
            for (AgentforceTrackingReadinessAction.Response response : responses) {
                System.assertEquals(context.implementationId, response.implementationId);
                System.assertEquals(context.runId, response.validationRunId);
                System.assertEquals('Fail', response.readinessStatus);
                System.assertEquals('Core Fallback', response.provider);
                System.assertEquals(true, response.currentScopeAuthoritative, 'The facade must calculate scope through the trusted post-root-authorization read path.');
                System.assertEquals(1, response.openCriticalBlockers);
                Map<String, Object> payload = (Map<String, Object>) JSON.deserializeUntyped(response.findingsJson);
                System.assertEquals('1.0', payload.get('schemaVersion'));
                System.assertEquals(false, payload.get('truncated'));
                List<Object> findings = (List<Object>) payload.get('findings');
                System.assertEquals(1, findings.size());
                Map<String, Object> finding = (Map<String, Object>) findings[0];
                System.assertEquals(String.valueOf(context.findingId), finding.get('id'));
                System.assertEquals('Missing Property', finding.get('type'));
                System.assertEquals('Critical', finding.get('severity'));
                System.assertEquals('Synthetic server evidence', finding.get('evidence'));
                System.assertEquals('Synthetic reporting risk', finding.get('businessImpact'));
                System.assertEquals('Correct the property and revalidate.', finding.get('suggestedAction'));
                System.assertEquals(Decimal.valueOf('95'), (Decimal) finding.get('confidence'));
                System.assertEquals(String.valueOf(context.assetId), finding.get('assetId'));
                System.assertEquals('Synthetic Android', finding.get('assetName'));
                System.assertEquals('Android', finding.get('platform'));
            }
            System.assertEquals(dmlBefore, Limits.getDmlStatements(), 'The readiness facade must perform no DML.');
        }
        System.runAs(adminUser()) {
            System.assertEquals(runsBefore, [SELECT COUNT() FROM Validation_Run__c]);
            System.assertEquals(findingsBefore, [SELECT COUNT() FROM Validation_Finding__c]);
        }
    }

    @IsTest static void latestRunOnlyFindingsAndAggregateCountsRemainExactWhenJsonIsTruncated() {
        ReadContext context = sharedReadContext('Latest Run Findings', 'LATEST-RUN-FINDINGS', 'Latest Run Account', false, false);
        System.runAs(adminUser()) {
            addHistoricalAndBoundedLatestFindings(context);
        }
        System.runAs(agentUser()) {
            AgentforceTrackingReadinessAction.Response response = readiness(context.telemetryKey);
            System.assertEquals(context.runId, response.validationRunId);
            System.assertEquals(26, response.openCriticalBlockers, 'Aggregate count includes all latest-run Critical findings, including rows beyond JSON bound.');
            System.assertEquals(26, response.openHighBlockers, 'Historical High findings must not count; all latest-run High findings must count.');
            System.assertEquals(true, response.findingsTruncated);
            Map<String,Object> payload = (Map<String,Object>) JSON.deserializeUntyped(response.findingsJson);
            System.assertEquals(true, payload.get('truncated'));
            System.assertEquals(50, ((List<Object>)payload.get('findings')).size());
            System.assert(!response.findingsJson.contains('OLDER_FINDING_MUST_NOT_APPEAR'));
            System.assertEquals(true, response.currentScopeAuthoritative);
        }
    }

    @IsTest static void twoHundredDuplicateReferencesFanOutOneReadWithoutMutation() {
        ReadContext context = sharedReadContext('Bulk Read Implementation', 'BULK-READ-KEY', 'Bulk Read Account', false, false);
        Integer runsBefore;
        Integer findingsBefore;
        System.runAs(adminUser()) {
            runsBefore = [SELECT COUNT() FROM Validation_Run__c];
            findingsBefore = [SELECT COUNT() FROM Validation_Finding__c];
        }
        System.runAs(agentUser()) {
            List<AgentforceTrackingReadinessAction.Request> requests = new List<AgentforceTrackingReadinessAction.Request>();
            for (Integer index = 0; index < 200; index++) requests.add(readinessRequest(Math.mod(index, 2) == 0 ? context.telemetryKey : context.implementationId));
            Integer dmlBefore = Limits.getDmlStatements();
            Integer queriesBefore = Limits.getQueries();

            List<AgentforceTrackingReadinessAction.Response> responses = AgentforceTrackingReadinessAction.run(requests);

            System.assertEquals(200, responses.size());
            for (AgentforceTrackingReadinessAction.Response response : responses) {
                System.assertEquals(context.implementationId, response.implementationId);
                System.assertEquals(context.runId, response.validationRunId);
                System.assertEquals(response.findingsJson, responses[0].findingsJson);
            }
            System.assert(Limits.getQueries() - queriesBefore < 15, 'Duplicate references must be coalesced into bounded reads.');
            System.assertEquals(dmlBefore, Limits.getDmlStatements());
        }
        System.runAs(adminUser()) {
            System.assertEquals(runsBefore, [SELECT COUNT() FROM Validation_Run__c]);
            System.assertEquals(findingsBefore, [SELECT COUNT() FROM Validation_Finding__c]);
        }
    }

    @IsTest static void privateUnrelatedRootAndNameLikeInputAreDeniedWithoutCandidateLeakage() {
        ReadContext privateContext;
        System.runAs(adminUser()) {
            privateContext = readContext('Private North Rollout', 'PRIVATE-NORTH-KEY', 'Private Synthetic Group', true, false);
        }
        System.runAs(agentUser()) {
            Integer dmlBefore = Limits.getDmlStatements();
            AgentforceTrackingReadinessAction.Response byId = readiness(privateContext.implementationId);
            AgentforceTrackingReadinessAction.Response byKey = readiness(privateContext.telemetryKey);
            AgentforceTrackingReadinessAction.Response missingId = readiness(nonexistentImplementationId(privateContext.implementationId));
            AgentforceTrackingReadinessAction.Response missingKey = readiness('NONEXISTENT-TELEMETRY-KEY');
            System.assertEquals(ROOT_NOT_VISIBLE, byId.errorCode);
            System.assertEquals(ROOT_NOT_VISIBLE, byKey.errorCode);
            System.assertEquals(ROOT_NOT_VISIBLE, missingId.errorCode);
            System.assertEquals(ROOT_NOT_VISIBLE, missingKey.errorCode);
            assertSamePublicResponse(byId, byKey);
            assertSamePublicResponse(byId, missingId);
            assertSamePublicResponse(byId, missingKey);
            System.assert(!JSON.serialize(byId).contains('North'));
            System.assertEquals(dmlBefore, Limits.getDmlStatements());
        }
    }

    @IsTest static void visibleReasonsDoNotLeakHiddenLifecycleAndGateParityIsPreserved() {
        ReadContext context = sharedReadContext('Lifecycle Hidden Implementation', 'LIFECYCLE-HIDDEN', 'Lifecycle Account', true, false);
        System.runAs(agentUser()) {
            AgentforceTrackingReadinessAction.Response response = readiness(context.telemetryKey);
            System.assertEquals(false, response.goLiveEligible);
            System.assertEquals(new List<String>{'LIFECYCLE_PREREQUISITES_REQUIRED'}, response.goLiveReasonCodes);
            System.assert(!response.goLiveReasonCodes.contains('CUSTOMER_SIGNOFF_REQUIRED'));
            System.assert(!response.goLiveReasonCodes.contains('ONBOARDING_TASKS_INVALID'));

            Database.SaveResult liveAttempt = Database.update(new Implementation__c(Id=context.implementationId, Status__c='Live'), false, AccessLevel.SYSTEM_MODE);
            System.assertEquals(response.goLiveEligible, liveAttempt.isSuccess(), 'The public eligibility Boolean must match the hard Live gate without exposing its hidden lifecycle reasons.');
        }
    }

    @IsTest static void authorizedReadAssessmentUsesTrustedScopeOnlyAfterRootAuthorization() {
        ReadContext context = sharedReadContext('Trusted Scope Root', 'TRUSTED-SCOPE-ROOT', 'Trusted Scope Account', true, false);
        System.runAs(agentUser()) {
            AgentforceTrackingReadinessAction.Response response = readiness(context.telemetryKey);
            System.assertEquals(true, response.currentScopeAuthoritative);
            System.assertEquals(false, response.goLiveEligible, 'The public facade must preserve lifecycle gate enforcement.');
        }
    }

    @IsTest static void staleAndChangedScopeAreReadOnlyVisibleAuthorityFailures() {
        ReadContext context = sharedReadContext('Stale Scope Implementation', 'STALE-SCOPE', 'Stale Scope Account', true, true);
        Integer runsBefore;
        System.runAs(adminUser()) {
            TrackingOpsValidationTestFactory.requirement(context.implementationId, context.assetId, 'product_viewed', null, null, 'High');
            runsBefore = [SELECT COUNT() FROM Validation_Run__c];
        }
        System.runAs(agentUser()) {
            AgentforceTrackingReadinessAction.Response response = readiness(context.telemetryKey);
            System.assertEquals(false, response.authoritative);
            System.assertEquals(false, response.currentScopeAuthoritative);
            System.assertEquals(false, response.timestampAuthoritative);
            System.assert(response.goLiveReasonCodes.contains('SCOPE_REVALIDATION_REQUIRED'));
            System.assert(response.goLiveReasonCodes.contains('EVIDENCE_STALE'));
        }
        System.runAs(adminUser()) {
            System.assertEquals(runsBefore, [SELECT COUNT() FROM Validation_Run__c]);
        }
    }

    @IsTest static void noPersistedRunReturnsInsufficientEvidenceWithoutCreatingOne() {
        Implementation__c implementation;
        System.runAs(adminUser()) {
            sequence++;
            Account account = new Account(Name='No Run Account'); TrackingOpsValidationTestFactory.insertTestOnly(new List<SObject>{account});
            Opportunity opportunity = new Opportunity(Name='No Run Opportunity', AccountId=account.Id, StageName='Prospecting', CloseDate=Date.today()); TrackingOpsValidationTestFactory.insertTestOnly(new List<SObject>{opportunity});
            implementation = new Implementation__c(Name='No Run Implementation', Account__c=account.Id, Opportunity__c=opportunity.Id,
                Source_Opportunity_Key__c='no-run-' + sequence, Telemetry_Key__c='NO-RUN-' + sequence); TrackingOpsValidationTestFactory.insertTestOnly(new List<SObject>{implementation});
            grantRead(implementation.Id, runtimeGroup().Id);
        }
        System.runAs(agentUser()) {
            AgentforceTrackingReadinessAction.Response response = readiness(implementation.Telemetry_Key__c);
            System.assertEquals('Insufficient Evidence', response.readinessStatus);
            System.assertEquals('AUTHORITATIVE_RUN_MISSING', response.timestampAuthorityCode);
        }
        System.runAs(adminUser()) {
            System.assertEquals(0, [SELECT COUNT() FROM Validation_Run__c WHERE Implementation__c=:implementation.Id]);
        }
    }

    @IsTest static void executeRejectsUnauthorizedAndTamperedStateWithoutWork() {
        RemediationContext context;
        System.runAs(adminUser()) { context = remediationContext(); }
        User unauthorized = userFor('afdeny', 'Denied User'); Database.insert(unauthorized, true, AccessLevel.SYSTEM_MODE);
        System.runAs(unauthorized) {
            AgentforceRemediationExecuteAction.Response denied = execute(context.pending.recommendationId, context.pending.approvalNonce, context.pending.recommendationVersion);
            System.assertEquals('Failed', denied.outcome); System.assertEquals('REMEDIATION_PERMISSION_REQUIRED', denied.errorCode);
        }
        System.runAs(adminUser()) {
            System.assertEquals('APPROVAL_STATE_INVALID', execute(context.pending.recommendationId, 'tampered', context.pending.recommendationVersion).errorCode);
            System.assertEquals('APPROVAL_STATE_INVALID', execute(context.pending.recommendationId, context.pending.approvalNonce, 99).errorCode);
            System.assertEquals(0, [SELECT COUNT() FROM Case]); System.assertEquals(0, [SELECT COUNT() FROM Task]);
        }
    }

    @IsTest static void executeReturnsCommittedIdsAndIdempotentReplay() {
        System.runAs(adminUser()) {
            RemediationContext context = remediationContext();
            AgentforceRemediationExecuteAction.Response first = execute(context.pending.recommendationId, context.pending.approvalNonce, context.pending.recommendationVersion);
            System.assertEquals('Succeeded', first.outcome); System.assertNotEquals(null, first.caseId); System.assertNotEquals(null, first.taskId);
            AgentforceRemediationExecuteAction.Response replay = execute(context.pending.recommendationId, context.pending.approvalNonce, context.pending.recommendationVersion);
            System.assertEquals('Succeeded', replay.outcome); System.assertEquals(first.caseId, replay.caseId); System.assertEquals(first.taskId, replay.taskId);
            System.assertEquals(1, [SELECT COUNT() FROM Case WHERE Agent_Recommendation__c=:context.pending.recommendationId]);
            System.assertEquals(1, [SELECT COUNT() FROM Task WHERE Agent_Recommendation__c=:context.pending.recommendationId]);
        }
    }

    @IsTest static void executePreservesStaleFailureWithoutFalseSuccess() {
        System.runAs(adminUser()) {
            RemediationContext context = remediationContext(System.now().addHours(-25));
            AgentforceRemediationExecuteAction.Response result = execute(context.pending.recommendationId, context.pending.approvalNonce, context.pending.recommendationVersion);
            System.assertEquals('Failed', result.outcome); System.assertEquals('EVIDENCE_STALE', result.errorCode);
            System.assertEquals(null, result.caseId); System.assertEquals(null, result.taskId);
            System.assertEquals(0, [SELECT COUNT() FROM Case]); System.assertEquals(0, [SELECT COUNT() FROM Task]);
        }
    }

    private static ReadContext readContext(String implementationName, String telemetryKey, String accountName, Boolean pass, Boolean stale) {
        sequence++;
        Account account = new Account(Name=accountName); TrackingOpsValidationTestFactory.insertTestOnly(new List<SObject>{account});
        Opportunity opportunity = new Opportunity(Name='Read opportunity ' + sequence, AccountId=account.Id, StageName='Prospecting', CloseDate=Date.today()); TrackingOpsValidationTestFactory.insertTestOnly(new List<SObject>{opportunity});
        Implementation__c implementation = new Implementation__c(Name=implementationName, Account__c=account.Id, Opportunity__c=opportunity.Id,
            Source_Opportunity_Key__c='read-' + sequence, Telemetry_Key__c=telemetryKey, Health__c='On Track'); TrackingOpsValidationTestFactory.insertTestOnly(new List<SObject>{implementation});
        Asset asset = new Asset(Name='Synthetic Android', AccountId=account.Id, Implementation__c=implementation.Id, Platform__c='Android', TrackingOps_Key__c='read-asset-' + sequence); TrackingOpsValidationTestFactory.insertTestOnly(new List<SObject>{asset});
        TrackingOpsValidationTestFactory.requirement(implementation.Id, asset.Id, 'purchase_completed', 'order_value', 'Decimal', 'Critical');
        Datetime evidenceAt = stale ? System.now().addHours(-25) : System.now();
        Validation_Run__c runRecord = new Validation_Run__c(Name='Persisted read run ' + sequence, Implementation__c=implementation.Id,
            Started_At__c=System.now().addMinutes(-2), Completed_At__c=System.now(), Window_Start__c=System.now().addHours(-1), Window_End__c=System.now(),
            Evidence_At__c=evidenceAt, Overall_Status__c=pass?'Pass':'Fail', Coverage_Percent__c=pass?100:50,
            Telemetry_Source__c='Core Fallback', Execution_Id__c='read-run-' + sequence, Scope_Fingerprint__c=TrackingScopeFingerprint.forImplementation(implementation.Id));
        TrackingOpsValidationTestFactory.insertTestOnly(new List<SObject>{runRecord});
        Id findingId;
        if (!pass) {
            Validation_Finding__c finding = new Validation_Finding__c(Name='Persisted missing property ' + sequence, Implementation__c=implementation.Id,
                Validation_Run__c=runRecord.Id, Asset__c=asset.Id, Type__c='Missing Property', Severity__c='Critical', Status__c='Open',
                Evidence__c='Synthetic server evidence', Business_Impact__c='Synthetic reporting risk', Suggested_Action__c='Correct the property and revalidate.', Confidence__c=95);
            TrackingOpsValidationTestFactory.insertTestOnly(new List<SObject>{finding}); findingId=finding.Id;
        }
        ReadContext context = new ReadContext(); context.implementationId=implementation.Id; context.implementationName=implementationName;
        context.telemetryKey=telemetryKey; context.runId=runRecord.Id; context.findingId=findingId; context.assetId=asset.Id; return context;
    }

    /** Scope fingerprints require child-object read access, so fixture construction stays outside the restricted Agent User context. */
    private static ReadContext sharedReadContext(String implementationName, String telemetryKey, String accountName, Boolean pass, Boolean stale) {
        ReadContext context;
        System.runAs(adminUser()) {
            context = readContext(implementationName, telemetryKey, accountName, pass, stale);
            grantRead(context.implementationId, runtimeGroup().Id);
        }
        return context;
    }
    private static void addHistoricalAndBoundedLatestFindings(ReadContext context) {
        Validation_Run__c olderRun = new Validation_Run__c(Name='Older persisted run', Implementation__c=context.implementationId,
            Started_At__c=System.now().addHours(-3), Completed_At__c=System.now().addHours(-2), Window_Start__c=System.now().addHours(-4),
            Window_End__c=System.now().addHours(-3), Evidence_At__c=System.now().addHours(-3), Overall_Status__c='Fail', Coverage_Percent__c=25,
            Telemetry_Source__c='Core Fallback', Execution_Id__c='older-run-findings', Scope_Fingerprint__c=TrackingScopeFingerprint.forImplementation(context.implementationId));
        TrackingOpsValidationTestFactory.insertTestOnly(new List<SObject>{olderRun});
        Validation_Finding__c historical = new Validation_Finding__c(Name='Historical open finding', Implementation__c=context.implementationId,
            Validation_Run__c=olderRun.Id, Asset__c=context.assetId, Type__c='Duplicate Spike', Severity__c='High', Status__c='Open',
            Evidence__c='OLDER_FINDING_MUST_NOT_APPEAR', Business_Impact__c='Historical only', Suggested_Action__c='Do not serialize');
        TrackingOpsValidationTestFactory.insertTestOnly(new List<SObject>{historical});
        List<SObject> latestFindings = new List<SObject>();
        for (Integer index=0; index<51; index++) latestFindings.add(new Validation_Finding__c(Name='Latest bounded finding '+index,
            Implementation__c=context.implementationId, Validation_Run__c=context.runId, Asset__c=context.assetId,
            Type__c=index<25?'Missing Property':'Duplicate Spike', Severity__c=index<25?'Critical':'High', Status__c='Open',
            Evidence__c='LATEST_FINDING_'+index, Business_Impact__c='Latest impact', Suggested_Action__c='Latest action', Confidence__c=90));
        TrackingOpsValidationTestFactory.insertTestOnly(latestFindings);
    }

    private static AgentforceTrackingReadinessAction.Request readinessRequest(Object reference) {
        AgentforceTrackingReadinessAction.Request request = new AgentforceTrackingReadinessAction.Request(); request.implementationReference=String.valueOf(reference); return request;
    }
    private static AgentforceTrackingReadinessAction.Response readiness(Object reference) {
        return AgentforceTrackingReadinessAction.run(new List<AgentforceTrackingReadinessAction.Request>{readinessRequest(reference)})[0];
    }
    private static Id nonexistentImplementationId(Id existingImplementationId) {
        String value = String.valueOf(existingImplementationId).substring(0, 15);
        String replacement = value.substring(14, 15) == 'Z' ? 'Y' : 'Z';
        return Id.valueOf(value.substring(0, 14) + replacement);
    }
    private static void assertSamePublicResponse(AgentforceTrackingReadinessAction.Response expected, AgentforceTrackingReadinessAction.Response actual) {
        System.assertEquals(JSON.serialize(expected), JSON.serialize(actual), 'Private and nonexistent references must return indistinguishable public DTOs.');
    }
    private static void grantRead(Id implementationId, Id userId) {
        Database.insert(new Implementation__Share(ParentId=implementationId, UserOrGroupId=userId, AccessLevel='Read', RowCause='Manual'), true, AccessLevel.SYSTEM_MODE);
    }
    private static AgentforceRemediationExecuteAction.Response execute(Id recommendationId, String nonce, Decimal version) {
        AgentforceRemediationExecuteAction.Request request = new AgentforceRemediationExecuteAction.Request();
        request.recommendationId=recommendationId; request.approvalNonce=nonce; request.version=version;
        return AgentforceRemediationExecuteAction.execute(new List<AgentforceRemediationExecuteAction.Request>{request})[0];
    }
    private static RemediationContext remediationContext() { return remediationContext(System.now()); }
    private static RemediationContext remediationContext(Datetime evidenceAt) {
        sequence++;
        Account account = new Account(Name='Synthetic Agentforce account'); TrackingOpsValidationTestFactory.insertTestOnly(new List<SObject>{account});
        Contact contact = new Contact(LastName='Synthetic owner', AccountId=account.Id); TrackingOpsValidationTestFactory.insertTestOnly(new List<SObject>{contact});
        Opportunity opportunity = new Opportunity(Name='Synthetic Agentforce opportunity', AccountId=account.Id, StageName='Prospecting', CloseDate=Date.today()); TrackingOpsValidationTestFactory.insertTestOnly(new List<SObject>{opportunity});
        Implementation__c implementation = new Implementation__c(Name='Synthetic Agentforce implementation', Account__c=account.Id, Opportunity__c=opportunity.Id,
            Technical_Owner__c=contact.Id, Implementation_Consultant__c=UserInfo.getUserId(), Source_Opportunity_Key__c='af-' + sequence); TrackingOpsValidationTestFactory.insertTestOnly(new List<SObject>{implementation});
        Asset asset = new Asset(Name='Synthetic Android property', AccountId=account.Id, Implementation__c=implementation.Id, Platform__c='Android', TrackingOps_Key__c='af-asset-' + sequence); TrackingOpsValidationTestFactory.insertTestOnly(new List<SObject>{asset});
        Validation_Run__c runRecord = new Validation_Run__c(Name='Agentforce remediation run', Implementation__c=implementation.Id, Started_At__c=System.now().addMinutes(-2),
            Completed_At__c=System.now(), Window_Start__c=System.now().addHours(-1), Window_End__c=System.now(), Evidence_At__c=evidenceAt, Overall_Status__c='Fail',
            Telemetry_Source__c='Core Fallback', Execution_Id__c='af-remediation-' + sequence, Scope_Fingerprint__c=TrackingScopeFingerprint.forImplementation(implementation.Id));
        TrackingOpsValidationTestFactory.insertTestOnly(new List<SObject>{runRecord});
        Validation_Finding__c finding = new Validation_Finding__c(Name='Agentforce missing property', Implementation__c=implementation.Id, Validation_Run__c=runRecord.Id,
            Asset__c=asset.Id, Type__c='Missing Property', Severity__c='Critical', Status__c='Open', Evidence__c='Synthetic server evidence',
            Business_Impact__c='Synthetic reporting risk', Suggested_Action__c='Correct server-owned telemetry'); TrackingOpsValidationTestFactory.insertTestOnly(new List<SObject>{finding});
        RemediationApprovalService.PendingRequest request = new RemediationApprovalService.PendingRequest(); request.implementationId=implementation.Id; request.findingId=finding.Id;
        RemediationContext context = new RemediationContext(); context.pending=RemediationRecommendationService.create(new List<RemediationApprovalService.PendingRequest>{request})[0];
        System.assertEquals('Pending Approval', context.pending.outcome); return context;
    }
    private static User userFor(String alias, String lastName) {
        return new User(Alias=alias, Email=alias+'@test.invalid', EmailEncodingKey='UTF-8', LastName=lastName,
            LanguageLocaleKey='en_US', LocaleSidKey='en_US', ProfileId=UserInfo.getProfileId(), TimeZoneSidKey='Europe/Rome',
            Username=alias+'.'+Datetime.now().getTime()+'@test.invalid');
    }
    private static User adminUser() { return [SELECT Id FROM User WHERE Alias='afsafe' LIMIT 1]; }
    private static User agentUser() { return [SELECT Id FROM User WHERE Alias='afread' LIMIT 1]; }
    private static Group runtimeGroup() { return [SELECT Id FROM Group WHERE DeveloperName='TrackingOps_Agent_Runtime_Test' LIMIT 1]; }
    private class ReadContext { Id implementationId; String implementationName; String telemetryKey; Id runId; Id findingId; Id assetId; }
    private class RemediationContext { RemediationApprovalService.Result pending; }
}
