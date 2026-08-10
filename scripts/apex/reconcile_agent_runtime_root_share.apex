String telemetryKey = 'LCI-FY27-IMPLEMENTATION';
Group runtimeGroup = [SELECT Id FROM Group WHERE DeveloperName = 'TrackingOps_Agent_Runtime' LIMIT 1];
Implementation__c implementation = [SELECT Id FROM Implementation__c WHERE Telemetry_Key__c = :telemetryKey LIMIT 1];
List<Implementation__Share> shares = [SELECT Id, AccessLevel FROM Implementation__Share WHERE ParentId = :implementation.Id AND UserOrGroupId = :runtimeGroup.Id AND RowCause = 'Manual'];
System.assert(shares.size() <= 1, 'Runtime root share must not be duplicated.');
if (shares.isEmpty()) insert new Implementation__Share(ParentId=implementation.Id, UserOrGroupId=runtimeGroup.Id, AccessLevel='Read', RowCause='Manual');
else System.assertEquals('Read', shares[0].AccessLevel, 'Runtime root share must remain read-only.');
