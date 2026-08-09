/*
 * Deletes only the stable-keyed TrackingOps synthetic LumenCasa graph.
 * Every candidate is inspected before the first DML statement. A missing or
 * unexpected ownership marker aborts the reset rather than deleting user work.
 */
String accountName = 'LumenCasa Italia S.p.A. (Synthetic)';
String opportunityName = 'LumenCasa Digital Analytics Rollout FY27';
String initialExecutionId = 'TRACKINGOPS-LUMENCASA-INITIAL-V1-VALIDATION';
String correctedExecutionId = 'TRACKINGOPS-LUMENCASA-CORRECTED-V1-VALIDATION';
Set<String> contactEmails = new Set<String>{
    'giulia.bianchi.synthetic@trackingops.example',
    'marco.conti.synthetic@trackingops.example',
    'elena.russo.synthetic@trackingops.example'
};
Set<String> requirementNames = new Set<String>{
    'LumenCasa Seed - page_view', 'LumenCasa Seed - product_viewed',
    'LumenCasa Seed - add_to_cart', 'LumenCasa Seed - checkout_started',
    'LumenCasa Seed - purchase_completed.order_value'
};
Set<String> evidenceIds = new Set<String>{
    'TRACKINGOPS-LUMENCASA-INITIAL-V1-WEB-PAGE',
    'TRACKINGOPS-LUMENCASA-INITIAL-V1-WEB-PRODUCT',
    'TRACKINGOPS-LUMENCASA-INITIAL-V1-WEB-CART',
    'TRACKINGOPS-LUMENCASA-INITIAL-V1-WEB-CHECKOUT',
    'TRACKINGOPS-LUMENCASA-INITIAL-V1-WEB-PURCHASE',
    'TRACKINGOPS-LUMENCASA-INITIAL-V1-IOS-PURCHASE',
    'TRACKINGOPS-LUMENCASA-INITIAL-V1-ANDROID-PURCHASE'
};
Set<String> productCodes = new Set<String>{'TRACKINGOPS-WEB-ANALYTICS', 'TRACKINGOPS-MOBILE-ANALYTICS'};

List<Account> accounts = [SELECT Id FROM Account WHERE Name = :accountName LIMIT 2];
if (accounts.isEmpty()) {
    System.debug(LoggingLevel.WARN, 'No TrackingOps synthetic LumenCasa Account found; reset is already complete.');
} else {
    System.assertEquals(1, accounts.size(), 'RESET_AMBIGUOUS_ACCOUNT: Refusing to delete more than one matching Account.');
    Id accountId = accounts[0].Id;
    List<Opportunity> opportunities = [SELECT Id, Name FROM Opportunity WHERE AccountId = :accountId];
    System.assertEquals(1, opportunities.size(), 'RESET_UNOWNED_OPPORTUNITY: The synthetic Account has an unexpected Opportunity.');
    System.assertEquals(opportunityName, opportunities[0].Name, 'RESET_UNOWNED_OPPORTUNITY: Opportunity name is not the synthetic fixture key.');
    Id opportunityId = opportunities[0].Id;

    List<Implementation__c> implementations = [
        SELECT Id, Opportunity__c, Source_Opportunity_Key__c
        FROM Implementation__c WHERE Account__c = :accountId
    ];
    System.assert(implementations.size() <= 1, 'RESET_UNOWNED_IMPLEMENTATION: The synthetic Account has an unexpected Implementation.');
    Set<Id> implementationIds = new Map<Id, Implementation__c>(implementations).keySet();
    if (!implementations.isEmpty()) {
        System.assertEquals(opportunityId, implementations[0].Opportunity__c, 'RESET_UNOWNED_IMPLEMENTATION: Implementation is not linked to the fixture Opportunity.');
        System.assertEquals(String.valueOf(opportunityId), implementations[0].Source_Opportunity_Key__c,
            'RESET_UNOWNED_IMPLEMENTATION: Source Opportunity Key does not prove fixture ownership.');
    }

    // Account children must be exclusively fixture records before any dependent delete.
    List<Contact> contacts = [SELECT Id, Email FROM Contact WHERE AccountId = :accountId];
    System.assertEquals(3, contacts.size(), 'RESET_UNOWNED_CONTACT: The synthetic Account has unexpected Contacts.');
    for (Contact contact : contacts) System.assert(contactEmails.contains(contact.Email), 'RESET_UNOWNED_CONTACT: Contact email is not a fixture key.');
    List<Asset> assets = [SELECT Id, Implementation__c, TrackingOps_Key__c, Product2Id FROM Asset WHERE AccountId = :accountId];
    System.assertEquals(3, assets.size(), 'RESET_UNOWNED_ASSET: The synthetic Account has unexpected Assets.');
    Set<String> expectedAssetKeys = new Set<String>{String.valueOf(opportunityId) + ':Web', String.valueOf(opportunityId) + ':iOS', String.valueOf(opportunityId) + ':Android'};
    for (Asset asset : assets) {
        System.assert(implementationIds.contains(asset.Implementation__c) && expectedAssetKeys.contains(asset.TrackingOps_Key__c),
            'RESET_UNOWNED_ASSET: Asset lacks the fixture Implementation/key combination.');
    }

    List<Tracking_Requirement__c> requirements = implementationIds.isEmpty() ? new List<Tracking_Requirement__c>() : [
        SELECT Id, Name FROM Tracking_Requirement__c WHERE Implementation__c IN :implementationIds
    ];
    for (Tracking_Requirement__c requirement : requirements) System.assert(requirementNames.contains(requirement.Name), 'RESET_UNOWNED_REQUIREMENT: Requirement name is not a fixture key.');
    List<Observed_Telemetry__c> telemetry = implementationIds.isEmpty() ? new List<Observed_Telemetry__c>() : [
        SELECT Id, External_Evidence_Id__c, Provider__c, Provenance__c FROM Observed_Telemetry__c WHERE Implementation__c IN :implementationIds
    ];
    for (Observed_Telemetry__c item : telemetry) System.assert(
        evidenceIds.contains(item.External_Evidence_Id__c) && item.Provider__c == 'CoreFallback'
            && (item.Provenance__c == 'TrackingOps synthetic LumenCasa initial fixture' || item.Provenance__c == 'TrackingOps synthetic LumenCasa corrected fixture'),
        'RESET_UNOWNED_TELEMETRY: Telemetry lacks the fixture evidence ID/provider/provenance.');
    List<Validation_Run__c> runs = implementationIds.isEmpty() ? new List<Validation_Run__c>() : [
        SELECT Id, Execution_Id__c, Telemetry_Source__c FROM Validation_Run__c WHERE Implementation__c IN :implementationIds
    ];
    Set<Id> runIds = new Map<Id, Validation_Run__c>(runs).keySet();
    for (Validation_Run__c run : runs) System.assert(
        (run.Execution_Id__c == initialExecutionId || run.Execution_Id__c == correctedExecutionId) && run.Telemetry_Source__c == 'Core Fallback',
        'RESET_UNOWNED_RUN: Validation run lacks a fixture execution ID/Core Fallback provenance.');
    List<Validation_Finding__c> findings = implementationIds.isEmpty() ? new List<Validation_Finding__c>() : [
        SELECT Id, Validation_Run__c, Type__c, Severity__c FROM Validation_Finding__c WHERE Implementation__c IN :implementationIds
    ];
    Set<Id> findingIds = new Map<Id, Validation_Finding__c>(findings).keySet();
    for (Validation_Finding__c finding : findings) System.assert(
        runIds.contains(finding.Validation_Run__c)
            && ((finding.Type__c == 'Missing Property' && finding.Severity__c == 'Critical')
                || (finding.Type__c == 'Duplicate Spike' && finding.Severity__c == 'High')),
        'RESET_UNOWNED_FINDING: Finding is not one of the two fixture defects.');
    List<Agent_Recommendation__c> recommendations = implementationIds.isEmpty() ? new List<Agent_Recommendation__c>() : [
        SELECT Id, Implementation__c, Validation_Finding__c, Validation_Run__c, Execution_Key__c, Decision__c, Execution_Status__c
        FROM Agent_Recommendation__c WHERE Implementation__c IN :implementationIds
    ];
    Set<Id> recommendationIds = new Map<Id, Agent_Recommendation__c>(recommendations).keySet();
    Set<String> recommendationKeys = new Set<String>();
    for (Agent_Recommendation__c recommendation : recommendations) {
        System.assert(findingIds.contains(recommendation.Validation_Finding__c) && runIds.contains(recommendation.Validation_Run__c),
            'RESET_UNOWNED_RECOMMENDATION: Recommendation does not reference fixture evidence.');
        if (recommendation.Execution_Status__c == 'Succeeded') {
            System.assert(recommendation.Decision__c == 'Approved' && String.isNotBlank(recommendation.Execution_Key__c),
                'RESET_UNOWNED_RECOMMENDATION: Executed recommendation lacks its approved execution key.');
            recommendationKeys.add(recommendation.Execution_Key__c);
        }
    }
    List<Case> cases = [
        SELECT Id, Implementation__c, Agent_Recommendation__c, TrackingOps_Remediation_Key__c FROM Case WHERE AccountId = :accountId
    ];
    for (Case blockerCase : cases) {
        Boolean hasCaseSuffix = String.isNotBlank(blockerCase.TrackingOps_Remediation_Key__c)
            && blockerCase.TrackingOps_Remediation_Key__c.endsWith(':case');
        String caseExecutionKey = hasCaseSuffix
            ? blockerCase.TrackingOps_Remediation_Key__c.substring(0, blockerCase.TrackingOps_Remediation_Key__c.length() - 5)
            : null;
        System.assert(recommendationIds.contains(blockerCase.Agent_Recommendation__c) && hasCaseSuffix
            && recommendationKeys.contains(caseExecutionKey), 'RESET_UNOWNED_CASE: Case lacks a fixture recommendation/execution key.');
    }
    List<Task> tasks = implementationIds.isEmpty() ? new List<Task>() : [
        SELECT Id, Implementation__c, WhatId, Agent_Recommendation__c, TrackingOps_Task_Key__c FROM Task
        WHERE Implementation__c IN :implementationIds OR WhatId IN :implementationIds
    ];
    for (Task taskRecord : tasks) {
        Boolean onboarding = taskRecord.Implementation__c != null && taskRecord.TrackingOps_Task_Key__c != null
            && taskRecord.TrackingOps_Task_Key__c.startsWith(String.valueOf(opportunityId) + ':onboarding:');
        Boolean hasTaskSuffix = String.isNotBlank(taskRecord.TrackingOps_Task_Key__c) && taskRecord.TrackingOps_Task_Key__c.endsWith(':task');
        String taskExecutionKey = hasTaskSuffix
            ? taskRecord.TrackingOps_Task_Key__c.substring(0, taskRecord.TrackingOps_Task_Key__c.length() - 5)
            : null;
        Boolean remediation = recommendationIds.contains(taskRecord.Agent_Recommendation__c) && hasTaskSuffix
            && recommendationKeys.contains(taskExecutionKey);
        System.assert(onboarding || remediation, 'RESET_UNOWNED_TASK: Task lacks a fixture onboarding or remediation key.');
    }

    // Products and standard-pricebook entries are reusable synthetic configuration.
    // Validate that this Opportunity uses only those records, then deliberately retain them.
    // Deleting catalog configuration would also encounter platform-owned history records and
    // is unnecessary because seed.apex converges those stable ProductCode records in place.
    List<Product2> products = [SELECT Id, ProductCode, TrackingOps_Platform__c FROM Product2 WHERE ProductCode IN :productCodes];
    System.assertEquals(2, products.size(), 'RESET_AMBIGUOUS_PRODUCT: Both fixture ProductCodes must resolve exactly once.');
    for (Product2 product : products) {
        String expectedPlatform = product.ProductCode == 'TRACKINGOPS-WEB-ANALYTICS' ? 'Web' : 'Mobile';
        System.assertEquals(expectedPlatform, product.TrackingOps_Platform__c, 'RESET_UNOWNED_PRODUCT: Fixture ProductCode has unexpected TrackingOps platform configuration.');
    }
    Set<Id> productIds = new Map<Id, Product2>(products).keySet();
    List<PricebookEntry> entries = [SELECT Id, Product2Id, Pricebook2.IsStandard FROM PricebookEntry WHERE Product2Id IN :productIds];
    Set<Id> entryIds = new Map<Id, PricebookEntry>(entries).keySet();
    for (PricebookEntry entry : entries) System.assert(entry.Pricebook2.IsStandard, 'RESET_UNOWNED_PRICEBOOK_ENTRY: Fixture Product is unexpectedly present in a non-standard Pricebook.');
    List<OpportunityLineItem> opportunityLines = [SELECT Id, OpportunityId, PricebookEntryId FROM OpportunityLineItem WHERE OpportunityId = :opportunityId];
    for (OpportunityLineItem line : opportunityLines) {
        System.assert(entryIds.contains(line.PricebookEntryId), 'RESET_UNOWNED_OLI: Fixture Opportunity contains a non-fixture PricebookEntry.');
    }

    // All preflight checks passed; delete only the verified dependency graph.
    if (!recommendations.isEmpty()) delete recommendations;
    if (!cases.isEmpty()) delete cases;
    if (!tasks.isEmpty()) delete tasks;
    if (!findings.isEmpty()) delete findings;
    if (!telemetry.isEmpty()) delete telemetry;
    if (!requirements.isEmpty()) delete requirements;
    if (!runs.isEmpty()) delete runs;
    if (!assets.isEmpty()) delete assets;
    if (!implementations.isEmpty()) delete implementations;
    if (!opportunityLines.isEmpty()) delete opportunityLines;
    delete opportunities;
    delete contacts;
    delete new Account(Id = accountId);
    System.debug(LoggingLevel.WARN, 'TrackingOps synthetic LumenCasa reset complete after ownership preflight; reusable synthetic Products and standard Pricebook Entries were retained.');
}
