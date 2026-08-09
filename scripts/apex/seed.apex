/*
 * TrackingOps synthetic LumenCasa initial runtime seed.
 * Run only after approved deployment. This script creates no real customer data.
 */
String accountName = 'LumenCasa Italia S.p.A. (Synthetic)';
String opportunityName = 'LumenCasa Digital Analytics Rollout FY27';
String seedPrefix = 'TRACKINGOPS-LUMENCASA-INITIAL-V1';

List<Account> accounts = [SELECT Id, Name FROM Account WHERE Name = :accountName LIMIT 2];
if (accounts.size() > 1) System.assert(false, 'SEED_AMBIGUOUS_ACCOUNT: Run reset before seeding.');
if (!accounts.isEmpty()) {
    List<Opportunity> priorOpportunities = [SELECT Id FROM Opportunity WHERE AccountId = :accounts[0].Id AND Name = :opportunityName LIMIT 2];
    System.assert(priorOpportunities.size() <= 1, 'SEED_AMBIGUOUS_OPPORTUNITY: Run reset before seeding.');
    if (priorOpportunities.size() == 1) {
        List<Implementation__c> priorImplementations = [SELECT Id, Status__c FROM Implementation__c WHERE Opportunity__c = :priorOpportunities[0].Id LIMIT 2];
        System.assert(priorImplementations.size() <= 1, 'SEED_AMBIGUOUS_IMPLEMENTATION: Run reset before seeding.');
        if (priorImplementations.size() == 1) {
            Integer correctedRuns = [SELECT COUNT() FROM Validation_Run__c WHERE Implementation__c = :priorImplementations[0].Id AND Execution_Id__c = 'TRACKINGOPS-LUMENCASA-CORRECTED-V1-VALIDATION'];
            Integer correctedTelemetry = [SELECT COUNT() FROM Observed_Telemetry__c WHERE Implementation__c = :priorImplementations[0].Id AND Provenance__c = 'TrackingOps synthetic LumenCasa corrected fixture'];
            System.assert(priorImplementations[0].Status__c != 'Live' && correctedRuns == 0 && correctedTelemetry == 0,
                'SEED_LIFECYCLE_COMPLETE: Corrected or Live fixture state exists. Run reset.apex before a new initial demo.');
        }
    }
}
Account account = accounts.isEmpty() ? new Account(Name = accountName, BillingCountry = 'Italy') : accounts[0];
if (account.Id == null) insert account; else update account;

Map<String, Contact> contactsByEmail = new Map<String, Contact>();
for (Contact contact : [SELECT Id, FirstName, LastName, Email, AccountId, Title FROM Contact WHERE AccountId = :account.Id AND Email IN ('giulia.bianchi.synthetic@trackingops.example', 'marco.conti.synthetic@trackingops.example', 'elena.russo.synthetic@trackingops.example')]) contactsByEmail.put(contact.Email, contact);
List<Contact> contactsToSave = new List<Contact>();
for (Contact desired : new List<Contact>{
    new Contact(FirstName = 'Giulia', LastName = 'Bianchi', Email = 'giulia.bianchi.synthetic@trackingops.example', Title = 'Executive Sponsor', AccountId = account.Id),
    new Contact(FirstName = 'Marco', LastName = 'Conti', Email = 'marco.conti.synthetic@trackingops.example', Title = 'Technical Owner', AccountId = account.Id),
    new Contact(FirstName = 'Elena', LastName = 'Russo', Email = 'elena.russo.synthetic@trackingops.example', Title = 'Analytics Owner', AccountId = account.Id)
}) {
    if (contactsByEmail.containsKey(desired.Email)) desired.Id = contactsByEmail.get(desired.Email).Id;
    contactsToSave.add(desired);
}
upsert contactsToSave;
Map<String, Id> contactIdsByEmail = new Map<String, Id>();
for (Contact contact : contactsToSave) contactIdsByEmail.put(contact.Email, contact.Id);

Map<String, Product2> productsByCode = new Map<String, Product2>();
for (Product2 product : [SELECT Id, ProductCode FROM Product2 WHERE ProductCode IN ('TRACKINGOPS-WEB-ANALYTICS', 'TRACKINGOPS-MOBILE-ANALYTICS')]) productsByCode.put(product.ProductCode, product);
List<Product2> productsToSave = new List<Product2>();
for (Product2 desired : new List<Product2>{
    new Product2(Name = 'Web Analytics', ProductCode = 'TRACKINGOPS-WEB-ANALYTICS', IsActive = true, TrackingOps_Platform__c = 'Web'),
    new Product2(Name = 'Mobile Analytics', ProductCode = 'TRACKINGOPS-MOBILE-ANALYTICS', IsActive = true, TrackingOps_Platform__c = 'Mobile')
}) {
    if (productsByCode.containsKey(desired.ProductCode)) desired.Id = productsByCode.get(desired.ProductCode).Id;
    productsToSave.add(desired);
}
upsert productsToSave;
Map<String, Id> productIdsByCode = new Map<String, Id>();
for (Product2 product : productsToSave) productIdsByCode.put(product.ProductCode, product.Id);

Pricebook2 standardPricebook = [SELECT Id, IsActive FROM Pricebook2 WHERE IsStandard = true LIMIT 1];
if (!standardPricebook.IsActive) { standardPricebook.IsActive = true; update standardPricebook; }
Map<Id, PricebookEntry> entriesByProduct = new Map<Id, PricebookEntry>();
for (PricebookEntry entry : [SELECT Id, Product2Id, UnitPrice, IsActive FROM PricebookEntry WHERE Pricebook2Id = :standardPricebook.Id AND Product2Id IN :productIdsByCode.values()]) entriesByProduct.put(entry.Product2Id, entry);
List<PricebookEntry> entriesToSave = new List<PricebookEntry>();
for (Id productId : productIdsByCode.values()) {
    PricebookEntry entry = entriesByProduct.containsKey(productId) ? entriesByProduct.get(productId) : new PricebookEntry(Pricebook2Id = standardPricebook.Id, Product2Id = productId);
    entry.UnitPrice = 100; entry.IsActive = true; entriesToSave.add(entry);
}
upsert entriesToSave;
Map<Id, Id> entryIdsByProduct = new Map<Id, Id>();
for (PricebookEntry entry : entriesToSave) entryIdsByProduct.put(entry.Product2Id, entry.Id);

List<Opportunity> opportunities = [SELECT Id, StageName, Pricebook2Id, TrackingOps_Telemetry_Key__c FROM Opportunity WHERE AccountId = :account.Id AND Name = :opportunityName LIMIT 2];
if (opportunities.size() > 1) System.assert(false, 'SEED_AMBIGUOUS_OPPORTUNITY: Run reset before seeding.');
Opportunity opportunity = opportunities.isEmpty() ? new Opportunity(Name = opportunityName, AccountId = account.Id, StageName = 'Proposal/Price Quote', CloseDate = Date.today(), Pricebook2Id = standardPricebook.Id, TrackingOps_Target_Go_Live__c = Date.today().addDays(30), TrackingOps_Telemetry_Key__c = 'LCI-FY27') : opportunities[0];
opportunity.TrackingOps_Telemetry_Key__c = 'LCI-FY27';
if (opportunity.Id == null) insert opportunity;
else if (opportunity.Pricebook2Id != standardPricebook.Id || opportunity.TrackingOps_Telemetry_Key__c != 'LCI-FY27') { opportunity.Pricebook2Id = standardPricebook.Id; update opportunity; }

Set<Id> existingEntryIds = new Set<Id>();
for (OpportunityLineItem line : [SELECT PricebookEntryId FROM OpportunityLineItem WHERE OpportunityId = :opportunity.Id]) existingEntryIds.add(line.PricebookEntryId);
List<OpportunityLineItem> linesToInsert = new List<OpportunityLineItem>();
for (Id entryId : entryIdsByProduct.values()) if (!existingEntryIds.contains(entryId)) linesToInsert.add(new OpportunityLineItem(OpportunityId = opportunity.Id, PricebookEntryId = entryId, Quantity = 1, TotalPrice = 100));
if (!linesToInsert.isEmpty()) insert linesToInsert;

List<Implementation__c> implementations = [SELECT Id, Executive_Sponsor__c, Technical_Owner__c, Analytics_Owner__c, Telemetry_Key__c FROM Implementation__c WHERE Opportunity__c = :opportunity.Id LIMIT 2];
if (implementations.size() > 1) System.assert(false, 'SEED_AMBIGUOUS_IMPLEMENTATION: Run reset before seeding.');
if (implementations.isEmpty()) {
    if (opportunity.StageName == 'Closed Won') System.assert(false, 'SEED_HANDOFF_MISSING: Opportunity is already Closed Won but has no Implementation. Reset and retry.');
    opportunity.StageName = 'Closed Won'; update opportunity; // invokes the deployed after-save Closed Won Flow
    implementations = [SELECT Id, Executive_Sponsor__c, Technical_Owner__c, Analytics_Owner__c, Telemetry_Key__c FROM Implementation__c WHERE Opportunity__c = :opportunity.Id LIMIT 2];
}
if (implementations.size() != 1) System.assert(false, 'SEED_HANDOFF_FAILED: Expected exactly one Implementation from the Closed Won Flow.');
Implementation__c implementation = implementations[0];
System.assertEquals('LCI-FY27-IMPLEMENTATION', implementation.Telemetry_Key__c, 'SEED_HANDOFF_FAILED: Expected stable implementation telemetry key.');
implementation.Executive_Sponsor__c = contactIdsByEmail.get('giulia.bianchi.synthetic@trackingops.example');
implementation.Technical_Owner__c = contactIdsByEmail.get('marco.conti.synthetic@trackingops.example');
implementation.Analytics_Owner__c = contactIdsByEmail.get('elena.russo.synthetic@trackingops.example');
implementation.Tracking_Plan_Reviewed__c = true;
update implementation;

List<Asset> assets = [SELECT Id, Platform__c, Telemetry_Key__c FROM Asset WHERE Implementation__c = :implementation.Id];
if (assets.size() != 3) System.assert(false, 'SEED_HANDOFF_FAILED: Expected exactly three Flow-created Assets.');
Map<String, Id> assetIdsByPlatform = new Map<String, Id>();
for (Asset asset : assets) {
    assetIdsByPlatform.put(asset.Platform__c, asset.Id);
    String expectedTelemetryKey = asset.Platform__c == 'Web' ? 'LCI-FY27-WEB-PROD' : (asset.Platform__c == 'iOS' ? 'LCI-FY27-IOS-PROD' : 'LCI-FY27-ANDROID-PROD');
    System.assertEquals(expectedTelemetryKey, asset.Telemetry_Key__c, 'SEED_HANDOFF_FAILED: Expected stable Asset telemetry key.');
}
if (!assetIdsByPlatform.keySet().containsAll(new Set<String>{'Web', 'iOS', 'Android'})) System.assert(false, 'SEED_HANDOFF_FAILED: Web, iOS, and Android Assets are required.');
String onboardingKeyPattern = String.valueOf(opportunity.Id) + ':onboarding:%';
Integer onboardingTaskCount = [SELECT COUNT() FROM Task WHERE Implementation__c = :implementation.Id AND TrackingOps_Task_Key__c LIKE :onboardingKeyPattern];
if (onboardingTaskCount != 6) System.assert(false, 'SEED_HANDOFF_FAILED: Expected exactly six Flow-created onboarding Tasks.');

Map<String, Tracking_Requirement__c> requirementsByName = new Map<String, Tracking_Requirement__c>();
Set<String> requirementNames = new Set<String>{'LumenCasa Seed - page_view', 'LumenCasa Seed - product_viewed', 'LumenCasa Seed - add_to_cart', 'LumenCasa Seed - checkout_started', 'LumenCasa Seed - purchase_completed.order_value'};
for (Tracking_Requirement__c requirement : [SELECT Id, Name FROM Tracking_Requirement__c WHERE Implementation__c = :implementation.Id AND Name IN :requirementNames]) requirementsByName.put(requirement.Name, requirement);
List<Tracking_Requirement__c> requirementsToSave = new List<Tracking_Requirement__c>();
for (Tracking_Requirement__c desired : new List<Tracking_Requirement__c>{
    new Tracking_Requirement__c(Name = 'LumenCasa Seed - page_view', Implementation__c = implementation.Id, Asset__c = assetIdsByPlatform.get('Web'), Event_Name__c = 'page_view', Required__c = true, Platform__c = 'Web', Journey__c = 'Browse', Business_Importance__c = 'Medium', Review_Status__c = 'Approved'),
    new Tracking_Requirement__c(Name = 'LumenCasa Seed - product_viewed', Implementation__c = implementation.Id, Asset__c = assetIdsByPlatform.get('Web'), Event_Name__c = 'product_viewed', Required__c = true, Platform__c = 'Web', Journey__c = 'Browse', Business_Importance__c = 'High', Review_Status__c = 'Approved'),
    new Tracking_Requirement__c(Name = 'LumenCasa Seed - add_to_cart', Implementation__c = implementation.Id, Asset__c = assetIdsByPlatform.get('Web'), Event_Name__c = 'add_to_cart', Required__c = true, Platform__c = 'Web', Journey__c = 'Cart', Business_Importance__c = 'High', Review_Status__c = 'Approved'),
    new Tracking_Requirement__c(Name = 'LumenCasa Seed - checkout_started', Implementation__c = implementation.Id, Asset__c = assetIdsByPlatform.get('Web'), Event_Name__c = 'checkout_started', Required__c = true, Platform__c = 'Web', Journey__c = 'Checkout', Business_Importance__c = 'High', Review_Status__c = 'Approved'),
    new Tracking_Requirement__c(Name = 'LumenCasa Seed - purchase_completed.order_value', Implementation__c = implementation.Id, Event_Name__c = 'purchase_completed', Property_Name__c = 'order_value', Expected_Data_Type__c = 'Decimal', Required__c = true, Platform__c = 'All', Journey__c = 'Purchase', Business_Importance__c = 'Critical', Review_Status__c = 'Approved')
}) {
    if (requirementsByName.containsKey(desired.Name)) desired.Id = requirementsByName.get(desired.Name).Id;
    requirementsToSave.add(desired);
}
upsert requirementsToSave;

Map<String, Observed_Telemetry__c> telemetryByExternalId = new Map<String, Observed_Telemetry__c>();
Set<String> telemetryIds = new Set<String>{seedPrefix + '-WEB-PAGE', seedPrefix + '-WEB-PRODUCT', seedPrefix + '-WEB-CART', seedPrefix + '-WEB-CHECKOUT', seedPrefix + '-WEB-PURCHASE', seedPrefix + '-IOS-PURCHASE', seedPrefix + '-ANDROID-PURCHASE'};
for (Observed_Telemetry__c observation : [SELECT Id, External_Evidence_Id__c FROM Observed_Telemetry__c WHERE External_Evidence_Id__c IN :telemetryIds]) telemetryByExternalId.put(observation.External_Evidence_Id__c, observation);
Datetime observedAt = System.now().addMinutes(-5);
List<Observed_Telemetry__c> telemetryToSave = new List<Observed_Telemetry__c>();
for (Observed_Telemetry__c desired : new List<Observed_Telemetry__c>{
    new Observed_Telemetry__c(Name = 'LumenCasa Web page_view (Synthetic)', External_Evidence_Id__c = seedPrefix + '-WEB-PAGE', Implementation__c = implementation.Id, Asset__c = assetIdsByPlatform.get('Web'), Event_Name__c = 'page_view', Observed_Count__c = 100, Last_Seen_At__c = observedAt, Duplicate_Rate__c = 0, Valid_Property_Rate__c = 100, Provider__c = 'CoreFallback', Provenance__c = 'TrackingOps synthetic LumenCasa initial fixture'),
    new Observed_Telemetry__c(Name = 'LumenCasa Web product_viewed (Synthetic)', External_Evidence_Id__c = seedPrefix + '-WEB-PRODUCT', Implementation__c = implementation.Id, Asset__c = assetIdsByPlatform.get('Web'), Event_Name__c = 'product_viewed', Observed_Count__c = 100, Last_Seen_At__c = observedAt, Duplicate_Rate__c = 0, Valid_Property_Rate__c = 100, Provider__c = 'CoreFallback', Provenance__c = 'TrackingOps synthetic LumenCasa initial fixture'),
    new Observed_Telemetry__c(Name = 'LumenCasa Web add_to_cart (Synthetic)', External_Evidence_Id__c = seedPrefix + '-WEB-CART', Implementation__c = implementation.Id, Asset__c = assetIdsByPlatform.get('Web'), Event_Name__c = 'add_to_cart', Observed_Count__c = 100, Last_Seen_At__c = observedAt, Duplicate_Rate__c = 0, Valid_Property_Rate__c = 100, Provider__c = 'CoreFallback', Provenance__c = 'TrackingOps synthetic LumenCasa initial fixture'),
    new Observed_Telemetry__c(Name = 'LumenCasa Web checkout_started (Synthetic)', External_Evidence_Id__c = seedPrefix + '-WEB-CHECKOUT', Implementation__c = implementation.Id, Asset__c = assetIdsByPlatform.get('Web'), Event_Name__c = 'checkout_started', Observed_Count__c = 100, Last_Seen_At__c = observedAt, Duplicate_Rate__c = 3, Valid_Property_Rate__c = 100, Provider__c = 'CoreFallback', Provenance__c = 'TrackingOps synthetic LumenCasa initial fixture'),
    new Observed_Telemetry__c(Name = 'LumenCasa Web purchase_completed (Synthetic)', External_Evidence_Id__c = seedPrefix + '-WEB-PURCHASE', Implementation__c = implementation.Id, Asset__c = assetIdsByPlatform.get('Web'), Event_Name__c = 'purchase_completed', Property_Name__c = 'order_value', Data_Type__c = 'Decimal', Observed_Count__c = 100, Last_Seen_At__c = observedAt, Duplicate_Rate__c = 0, Valid_Property_Rate__c = 100, Provider__c = 'CoreFallback', Provenance__c = 'TrackingOps synthetic LumenCasa initial fixture'),
    new Observed_Telemetry__c(Name = 'LumenCasa iOS purchase_completed (Synthetic)', External_Evidence_Id__c = seedPrefix + '-IOS-PURCHASE', Implementation__c = implementation.Id, Asset__c = assetIdsByPlatform.get('iOS'), Event_Name__c = 'purchase_completed', Property_Name__c = 'order_value', Data_Type__c = 'Decimal', Observed_Count__c = 100, Last_Seen_At__c = observedAt, Duplicate_Rate__c = 0, Valid_Property_Rate__c = 100, Provider__c = 'CoreFallback', Provenance__c = 'TrackingOps synthetic LumenCasa initial fixture'),
    new Observed_Telemetry__c(Name = 'LumenCasa Android purchase_completed (Synthetic)', External_Evidence_Id__c = seedPrefix + '-ANDROID-PURCHASE', Implementation__c = implementation.Id, Asset__c = assetIdsByPlatform.get('Android'), Event_Name__c = 'purchase_completed', Property_Name__c = 'order_value', Data_Type__c = 'Decimal', Observed_Count__c = 100, Last_Seen_At__c = observedAt, Duplicate_Rate__c = 0, Valid_Property_Rate__c = 0, Provider__c = 'CoreFallback', Provenance__c = 'TrackingOps synthetic LumenCasa initial fixture')
}) {
    if (telemetryByExternalId.containsKey(desired.External_Evidence_Id__c)) desired.Id = telemetryByExternalId.get(desired.External_Evidence_Id__c).Id;
    desired.Evidence_Hash__c = CoreTelemetryProvider.evidenceHash(desired);
    telemetryToSave.add(desired);
}
upsert telemetryToSave External_Evidence_Id__c;

TrackingPlanValidator.ValidationRequest request = new TrackingPlanValidator.ValidationRequest();
request.implementationId = implementation.Id; request.executionId = seedPrefix + '-VALIDATION'; request.persistResults = true; request.windowStart = System.now().addHours(-1); request.windowEnd = System.now();
TrackingPlanValidator.ValidationResponse response = TrackingPlanValidator.validate(new List<TrackingPlanValidator.ValidationRequest>{request})[0];
if (response.overallStatus != 'Fail' || response.findingCount != 2 || response.criticalFindings != 1) System.assert(false, 'SEED_VALIDATION_FAILED: Expected Fail with exactly one Critical and two total findings. ' + response.errorMessage);
System.debug(LoggingLevel.WARN, 'TrackingOps synthetic initial seed complete. Implementation=' + implementation.Id + ', Assets=3, onboardingTasks=6, validationRun=' + response.validationRunId + '. Core Fallback only.');
