@IsTest
private class TrackingOpsAutomationTest {
    private static Integer approvalSequence = 0;
    @TestSetup static void grantApprovalPermission() {
        PermissionSet consultant=[SELECT Id FROM PermissionSet WHERE Name='TrackingOps_Implementation_Consultant' LIMIT 1];
        insert new PermissionSetAssignment(AssigneeId=UserInfo.getUserId(),PermissionSetId=consultant.Id);
    }
    @IsTest static void handoffUsesGovernedPlatformAndConvergesOnReplay() {
        Account account = new Account(Name='Synthetic handoff'); insert account;
        Opportunity opportunity = new Opportunity(Name='Synthetic handoff', AccountId=account.Id, StageName='Closed Won', CloseDate=Date.today(), TrackingOps_Target_Go_Live__c=Date.today().addDays(30), Pricebook2Id=Test.getStandardPricebookId()); insert opportunity;
        addLine(opportunity.Id, 'Web'); addLine(opportunity.Id, 'Mobile');
        ClosedWonHandoffService.Request request = new ClosedWonHandoffService.Request(); request.opportunityId=opportunity.Id;
        List<ClosedWonHandoffService.Result> first=ClosedWonHandoffService.handoff(new List<ClosedWonHandoffService.Request>{request});
        System.assertEquals(true, first[0].succeeded); System.assertEquals(3, [SELECT count() FROM Asset]); System.assertEquals(6, [SELECT count() FROM Task]);
        ClosedWonHandoffService.Result replay=ClosedWonHandoffService.handoff(new List<ClosedWonHandoffService.Request>{request})[0];
        System.assertEquals(true,replay.alreadyExists); System.assertEquals(1,[SELECT count() FROM Implementation__c]); System.assertEquals(3,[SELECT count() FROM Asset]); System.assertEquals(6,[SELECT count() FROM Task]);
        System.assertEquals(Date.today().addDays(30),[SELECT Target_Go_Live__c FROM Implementation__c LIMIT 1].Target_Go_Live__c);
    }
    @IsTest static void handoffRejectsUnmappedProductScope() {
        Account account=new Account(Name='Synthetic unscoped'); insert account;
        Opportunity opportunity=new Opportunity(Name='Synthetic unscoped',AccountId=account.Id,StageName='Closed Won',CloseDate=Date.today(),Pricebook2Id=Test.getStandardPricebookId()); insert opportunity;
        Product2 product=new Product2(Name='Unmapped synthetic product',IsActive=true); insert product;
        PricebookEntry entry=new PricebookEntry(Pricebook2Id=Test.getStandardPricebookId(),Product2Id=product.Id,UnitPrice=1,IsActive=true); insert entry;
        insert new OpportunityLineItem(OpportunityId=opportunity.Id,PricebookEntryId=entry.Id,Quantity=1,TotalPrice=1);
        ClosedWonHandoffService.Request request=new ClosedWonHandoffService.Request(); request.opportunityId=opportunity.Id;
        ClosedWonHandoffService.Result result=ClosedWonHandoffService.handoff(new List<ClosedWonHandoffService.Request>{request})[0];
        System.assertEquals('RECOGNIZED_SCOPE_REQUIRED',result.errorCode); System.assertEquals(0,[SELECT count() FROM Implementation__c]);
    }
    @IsTest static void serverCreatedPendingRecommendationCanOnlyBeRejectedWithItsNonceAndVersion() {
        Id findingId=createFinding(); Validation_Finding__c finding=[SELECT Implementation__c FROM Validation_Finding__c WHERE Id=:findingId];
        RemediationApprovalService.PendingRequest proposal=new RemediationApprovalService.PendingRequest(); proposal.implementationId=finding.Implementation__c; proposal.findingId=findingId;
        RemediationApprovalService.Result pending=RemediationApprovalService.createPending(new List<RemediationApprovalService.PendingRequest>{proposal})[0];
        System.assertEquals('Pending Approval',pending.outcome);
        RemediationApprovalService.DecisionRequest reject=new RemediationApprovalService.DecisionRequest(); reject.recommendationId=pending.recommendationId; reject.decision='Reject'; reject.approvalNonce=pending.approvalNonce; reject.recommendationVersion=pending.recommendationVersion;
        RemediationApprovalService.Result result=RemediationApprovalService.decideAndExecute(new List<RemediationApprovalService.DecisionRequest>{reject})[0];
        System.assertEquals('Rejected',result.outcome); System.assertEquals(0,[SELECT count() FROM Case]); System.assertEquals(0,[SELECT count() FROM Task]);
        Agent_Recommendation__c stored=[SELECT Decision__c,Execution_Status__c FROM Agent_Recommendation__c WHERE Id=:pending.recommendationId]; System.assertEquals('Rejected',stored.Decision__c); System.assertEquals('Not Started',stored.Execution_Status__c);
    }
    @IsTest static void pendingRecommendationsAreBulkSafeAndConvergent() {
        Id firstFinding = createFinding(); Id secondFinding = createFinding();
        Map<Id, Validation_Finding__c> findings = new Map<Id, Validation_Finding__c>([SELECT Implementation__c FROM Validation_Finding__c WHERE Id IN :new Set<Id>{firstFinding, secondFinding}]);
        RemediationApprovalService.PendingRequest first = new RemediationApprovalService.PendingRequest(); first.implementationId=findings.get(firstFinding).Implementation__c; first.findingId=firstFinding;
        RemediationApprovalService.PendingRequest second = new RemediationApprovalService.PendingRequest(); second.implementationId=findings.get(secondFinding).Implementation__c; second.findingId=secondFinding;
        List<RemediationApprovalService.Result> created = RemediationApprovalService.createPending(new List<RemediationApprovalService.PendingRequest>{first, second});
        System.assertEquals('Pending Approval', created[0].outcome); System.assertEquals('Pending Approval', created[1].outcome);
        List<RemediationApprovalService.Result> replay = RemediationApprovalService.createPending(new List<RemediationApprovalService.PendingRequest>{first, second});
        System.assertEquals(created[0].recommendationId, replay[0].recommendationId); System.assertEquals(created[1].recommendationId, replay[1].recommendationId);
        System.assertEquals(2, [SELECT count() FROM Agent_Recommendation__c]);
    }
    private static Id createFinding() {
        approvalSequence++;
        Account account=new Account(Name='Synthetic approval'); insert account; Opportunity opportunity=new Opportunity(Name='Synthetic approval',AccountId=account.Id,StageName='Prospecting',CloseDate=Date.today()); insert opportunity;
        Implementation__c implementation=new Implementation__c(Name='Synthetic approval',Account__c=account.Id,Opportunity__c=opportunity.Id,Source_Opportunity_Key__c='approval-'+Test.getRunId()+'-'+approvalSequence); insert implementation;
        Asset asset=new Asset(Name='Synthetic approval asset',AccountId=account.Id,Implementation__c=implementation.Id,Platform__c='Web',TrackingOps_Key__c='approval-asset-'+Test.getRunId()+'-'+approvalSequence); insert asset;
        Validation_Run__c run=new Validation_Run__c(Name='Synthetic approval run',Implementation__c=implementation.Id,Started_At__c=System.now().addMinutes(-1),Completed_At__c=System.now(),Window_Start__c=System.now().addHours(-1),Window_End__c=System.now(),Overall_Status__c='Fail',Telemetry_Source__c='Core Fallback',Execution_Id__c='approval-run-'+Test.getRunId()+'-'+approvalSequence); insert run;
        Validation_Finding__c finding=new Validation_Finding__c(Name='Synthetic approval finding',Implementation__c=implementation.Id,Validation_Run__c=run.Id,Asset__c=asset.Id,Type__c='Missing Property',Severity__c='Critical',Status__c='Open',Evidence__c='Synthetic evidence',Suggested_Action__c='Correct synthetic telemetry'); insert finding; return finding.Id;
    }
    private static void addLine(Id opportunityId,String platform) {
        Product2 product=new Product2(Name='Synthetic '+platform,IsActive=true,TrackingOps_Platform__c=platform); insert product;
        PricebookEntry entry=new PricebookEntry(Pricebook2Id=Test.getStandardPricebookId(),Product2Id=product.Id,UnitPrice=1,IsActive=true); insert entry;
        insert new OpportunityLineItem(OpportunityId=opportunityId,PricebookEntryId=entry.Id,Quantity=1,TotalPrice=1);
    }
}
