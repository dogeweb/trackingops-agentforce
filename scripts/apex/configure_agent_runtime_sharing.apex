// Approved controlled-sharing setup. Run only with separate org-mutation approval.
// Grants the dedicated runtime identity read access to exactly the stable-key LumenCasa root.
String groupDeveloperName = 'TrackingOps_Agent_Runtime';
String groupName = 'TrackingOps Agent Runtime';

List<User> runtimeUsers = [
    SELECT Id, IsActive, Profile.Name
    FROM User
    WHERE IsActive = true AND Profile.Name = 'Einstein Agent User'
];
System.assertEquals(1, runtimeUsers.size(), 'Expected exactly one active Einstein Agent User runtime identity.');
User runtimeUser = runtimeUsers[0];

Map<String, PermissionSetAssignment> assignmentsByName = new Map<String, PermissionSetAssignment>();
for (PermissionSetAssignment assignment : [
    SELECT Id, PermissionSet.Name
    FROM PermissionSetAssignment
    WHERE AssigneeId = :runtimeUser.Id
]) assignmentsByName.put(assignment.PermissionSet.Name, assignment);
System.assert(assignmentsByName.containsKey('TrackingOps_Agent_User'), 'Runtime identity must have TrackingOps_Agent_User.');
for (String forbiddenPermissionSet : new Set<String>{'TrackingOps_Admin', 'TrackingOps_Implementation_Consultant'}) {
    System.assert(!assignmentsByName.containsKey(forbiddenPermissionSet), 'Runtime identity must not have ' + forbiddenPermissionSet + '.');
}

List<Group> groups = [SELECT Id, DeveloperName, Name, Type FROM Group WHERE DeveloperName = :groupDeveloperName];
if (groups.isEmpty()) {
    insert new Group(Name=groupName, DeveloperName=groupDeveloperName, Type='Regular');
    groups = [SELECT Id, DeveloperName, Name, Type FROM Group WHERE DeveloperName = :groupDeveloperName];
}
System.assertEquals(1, groups.size(), 'Expected exactly one TrackingOps_Agent_Runtime public group.');
System.assertEquals('Regular', groups[0].Type, 'Runtime group must be a public group.');
Group runtimeGroup = groups[0];

List<GroupMember> memberships = [
    SELECT Id FROM GroupMember WHERE GroupId = :runtimeGroup.Id AND UserOrGroupId = :runtimeUser.Id
];
System.assert(memberships.size() <= 1, 'Runtime group membership must not be duplicated.');
if (memberships.isEmpty()) insert new GroupMember(GroupId=runtimeGroup.Id, UserOrGroupId=runtimeUser.Id);

System.debug(LoggingLevel.INFO, 'Configured TrackingOps runtime group membership. Reconcile the root share in the separate non-setup transaction.');
