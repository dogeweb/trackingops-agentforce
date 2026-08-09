@IsTest
private class RemediationApprovalServiceTest {
    private static Integer contextSequence = 0;
    @TestSetup
    static void createApprovalUser() {
        PermissionSet admin = [SELECT Id FROM PermissionSet WHERE Name = 'TrackingOps_Admin' LIMIT 1];
        User approver = new User(
            Alias = 'topsapr', Email = 'approval.user@test.invalid', EmailEncodingKey = 'UTF-8',
            LastName = 'Approval User', LanguageLocaleKey = 'en_US', LocaleSidKey = 'en_US',
            ProfileId = UserInfo.getProfileId(), TimeZoneSidKey = 'America/Los_Angeles',
            Username = 'approval.user.' + Datetime.now().getTime() + '@test.invalid'
        );
        Database.insert(approver, true, AccessLevel.SYSTEM_MODE);
        Database.insert(new PermissionSetAssignment(AssigneeId = approver.Id, PermissionSetId = admin.Id), true, AccessLevel.SYSTEM_MODE);
    }

    @IsTest
    static void staleEvidenceWithValidNonceAndVersionCreatesNoWork() {
        System.runAs(approver()) {
            FindingContext context = createOpenFinding(System.now(), System.now().addHours(-25));
            RemediationApprovalService.Result pending = createPending(context);

            RemediationApprovalService.Result result = decide(pending, 'Approve');

            System.assertEquals('Failed', result.outcome);
            System.assertEquals('EVIDENCE_STALE', result.errorCode);
            System.assertEquals(0, [SELECT COUNT() FROM Case]);
            System.assertEquals(0, [SELECT COUNT() FROM Task]);
            System.assertEquals('Pending Approval', [SELECT Decision__c FROM Agent_Recommendation__c WHERE Id = :pending.recommendationId].Decision__c);
        }
    }

    @IsTest
    static void unauthorizedUserCannotCreateRecommendationOrWork() {
        FindingContext context;
        System.runAs(approver()) { context = createOpenFinding(); }
        User unauthorized = new User(
            Alias = 'topsuna', Email = 'unauthorized.user@test.invalid', EmailEncodingKey = 'UTF-8',
            LastName = 'Unauthorized User', LanguageLocaleKey = 'en_US', LocaleSidKey = 'en_US',
            ProfileId = UserInfo.getProfileId(), TimeZoneSidKey = 'America/Los_Angeles',
            Username = 'unauthorized.user.' + Datetime.now().getTime() + '@test.invalid'
        );
        Database.insert(unauthorized, true, AccessLevel.SYSTEM_MODE);
        System.runAs(unauthorized) {
            RemediationApprovalService.PendingRequest request = new RemediationApprovalService.PendingRequest();
            request.implementationId = context.implementationId;
            request.findingId = context.findingId;
            RemediationApprovalService.Result result = RemediationRecommendationService.create(new List<RemediationApprovalService.PendingRequest>{request})[0];
            System.assertEquals('Failed', result.outcome);
            System.assertEquals('REMEDIATION_PERMISSION_REQUIRED', result.errorCode);
            System.assertEquals(0, [SELECT COUNT() FROM Agent_Recommendation__c]);
            System.assertEquals(0, [SELECT COUNT() FROM Case]);
            // The unauthorized user must not need visibility to TrackingOps-only Task fields
            // to prove that the rejected request created no work of any kind.
            System.assertEquals(0, [SELECT COUNT() FROM Task]);
        }
    }

    @IsTest
    static void rejectionAuditsDecisionWithoutCreatingWork() {
        System.runAs(approver()) {
            FindingContext context = createOpenFinding();
            RemediationApprovalService.Result pending = createPending(context);
            RemediationApprovalService.Result result = decide(pending, 'Reject');

            System.assertEquals('Rejected', result.outcome);
            Agent_Recommendation__c audit = [SELECT Decision__c, Decided_By__c, Decided_At__c, Execution_Status__c FROM Agent_Recommendation__c WHERE Id = :pending.recommendationId];
            System.assertEquals('Rejected', audit.Decision__c);
            System.assertEquals(UserInfo.getUserId(), audit.Decided_By__c);
            System.assertNotEquals(null, audit.Decided_At__c);
            System.assertEquals('Not Started', audit.Execution_Status__c);
            System.assertEquals(0, [SELECT COUNT() FROM Case]);
            System.assertEquals(0, [SELECT COUNT() FROM Task WHERE TrackingOps_Task_Key__c != null]);
        }
    }

    @IsTest
    static void approvalUsesServerSnapshotAndCreatesRoutedCaseAndTask() {
        System.runAs(approver()) {
            FindingContext context = createOpenFinding();
            RemediationApprovalService.Result pending = createPending(context);
            System.assertEquals('Server evidence', pending.findingEvidence);
            System.assertEquals('Synthetic revenue reporting risk', pending.businessImpact);
            System.assertEquals('Core Fallback', pending.telemetrySource);
            System.assertEquals(context.assetName, pending.assetName);
            System.assertEquals('Android', pending.platform);
            System.assertEquals('Correct server-owned telemetry', pending.proposedAction);
            System.assertEquals('One Implementation Blocker Case routed to TrackingOps_Remediation and one remediation Task. Entitlement is a manual setup boundary and will not be created.', pending.recordsToCreate);

            RemediationApprovalService.Result result = decide(pending, 'Approve');

            System.assertEquals('Succeeded', result.outcome);
            Case blocker = [SELECT OwnerId, ContactId, AssetId FROM Case WHERE Id = :result.caseId];
            System.assertEquals('TrackingOps_Remediation', [SELECT DeveloperName FROM Group WHERE Id = :blocker.OwnerId].DeveloperName);
            System.assertEquals(context.contactId, blocker.ContactId);
            System.assertEquals(context.assetId, blocker.AssetId);
            System.assertNotEquals(null, result.taskId);
            Agent_Recommendation__c persisted = [SELECT Case__c, Created_Task_Id__c FROM Agent_Recommendation__c WHERE Id = :pending.recommendationId];
            System.assertEquals(result.caseId, persisted.Case__c, 'Queue-owned Case ID must come from the atomic server transaction.');
            System.assertEquals(String.valueOf(result.taskId), persisted.Created_Task_Id__c, 'Task ID must come from the atomic server transaction.');
        }
    }

    private static User approver() { return [SELECT Id FROM User WHERE Alias = 'topsapr' LIMIT 1]; }

    private static RemediationApprovalService.Result createPending(FindingContext context) {
        RemediationApprovalService.PendingRequest request = new RemediationApprovalService.PendingRequest();
        request.implementationId = context.implementationId;
        request.findingId = context.findingId;
        RemediationApprovalService.Result result = RemediationRecommendationService.create(new List<RemediationApprovalService.PendingRequest>{request})[0];
        System.assertEquals('Pending Approval', result.outcome);
        System.assertNotEquals(null, result.approvalNonce);
        System.assertEquals(1, result.recommendationVersion);
        return result;
    }

    private static RemediationApprovalService.Result decide(RemediationApprovalService.Result pending, String decision) {
        RemediationApprovalService.DecisionRequest request = new RemediationApprovalService.DecisionRequest();
        request.recommendationId = pending.recommendationId;
        request.decision = decision;
        request.approvalNonce = pending.approvalNonce;
        request.recommendationVersion = pending.recommendationVersion;
        return RemediationApprovalService.decideAndExecute(new List<RemediationApprovalService.DecisionRequest>{request})[0];
    }

    private static FindingContext createOpenFinding() {
        return createOpenFinding(System.now(), System.now());
    }

    private static FindingContext createOpenFinding(Datetime completedAt, Datetime evidenceAt) {
        contextSequence++;
        String key = String.valueOf(contextSequence);
        Account account = new Account(Name = 'Synthetic approval account');
        TrackingOpsValidationTestFactory.insertTestOnly(new List<SObject>{account});
        Contact contact = new Contact(LastName = 'Synthetic technical owner', AccountId = account.Id);
        TrackingOpsValidationTestFactory.insertTestOnly(new List<SObject>{contact});
        Opportunity opportunity = new Opportunity(Name = 'Synthetic approval opportunity', AccountId = account.Id, StageName = 'Prospecting', CloseDate = Date.today());
        TrackingOpsValidationTestFactory.insertTestOnly(new List<SObject>{opportunity});
        Implementation__c implementation = new Implementation__c(Name = 'Synthetic approval implementation', Account__c = account.Id,
            Opportunity__c = opportunity.Id, Technical_Owner__c = contact.Id, Implementation_Consultant__c = UserInfo.getUserId(),
            Source_Opportunity_Key__c = 'approval-ui-' + key);
        TrackingOpsValidationTestFactory.insertTestOnly(new List<SObject>{implementation});
        Asset asset = new Asset(Name = 'Synthetic Android property', AccountId = account.Id, Implementation__c = implementation.Id,
            Platform__c = 'Android', TrackingOps_Key__c = 'approval-ui-asset-' + key);
        TrackingOpsValidationTestFactory.insertTestOnly(new List<SObject>{asset});
        Validation_Run__c run = new Validation_Run__c(Name = 'Synthetic approval run', Implementation__c = implementation.Id,
            Started_At__c = completedAt.addMinutes(-1), Completed_At__c = completedAt, Window_Start__c = completedAt.addHours(-1),
            Window_End__c = completedAt, Evidence_At__c = evidenceAt, Overall_Status__c = 'Fail', Telemetry_Source__c = 'Core Fallback', Execution_Id__c = 'approval-ui-run-' + key,
            Scope_Fingerprint__c = TrackingScopeFingerprint.forImplementation(implementation.Id));
        TrackingOpsValidationTestFactory.insertTestOnly(new List<SObject>{run});
        Validation_Finding__c finding = new Validation_Finding__c(Name = 'Synthetic approval finding', Implementation__c = implementation.Id,
            Validation_Run__c = run.Id, Asset__c = asset.Id, Type__c = 'Missing Property', Severity__c = 'Critical', Status__c = 'Open',
            Evidence__c = 'Server evidence', Business_Impact__c = 'Synthetic revenue reporting risk', Suggested_Action__c = 'Correct server-owned telemetry');
        TrackingOpsValidationTestFactory.insertTestOnly(new List<SObject>{finding});
        FindingContext context = new FindingContext();
        context.implementationId = implementation.Id; context.findingId = finding.Id; context.runId = run.Id;
        context.assetId = asset.Id; context.assetName = asset.Name; context.contactId = contact.Id;
        return context;
    }

    private class FindingContext { Id implementationId; Id findingId; Id runId; Id assetId; Id contactId; String assetName; }
}
