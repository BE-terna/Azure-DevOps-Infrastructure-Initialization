targetScope = 'resourceGroup'

@description('Name of the managed identity. Used only for deterministic role-assignment naming.')
param managedIdentityName string

@description('Principal ID of the managed identity.')
param managedIdentityPrincipalId string

@description('Optional list of users/groups that should be eligible for the Contributor role on the managed resource group.')
param contributorsEligible string[] = []

@description('ISO 8601 duration for Contributor eligibility. Must comply with the applicable PIM expiration policy.')
param contributorEligibilityDuration string = 'P180D'

param expirationStartDate string = ''
param expirationDate string = dateTimeAdd(utcNow(), contributorEligibilityDuration)
param useRoundedDates bool = false

var scheduleInfo = empty(expirationStartDate)
  ? {
      expiration: {
        type: 'AfterDuration'
        duration: contributorEligibilityDuration
      }
    }
  : {
      startDateTime: useRoundedDates
        ? dateTimeAdd('${substring(expirationStartDate, 0, 11)}0000Z', 'PT1H')
        : expirationStartDate
      expiration: {
        type: 'AfterDateTime'
        endDateTime: useRoundedDates
          ? dateTimeAdd('${substring(expirationDate, 0, 7)}-01T00:59:59Z', '-PT8H')
          : expirationDate
      }
    }

var ownerRoleDefinitionId = '8e3af657-a8ff-443c-a75c-2fe8c4bcb635'
var contributorRoleDefinitionId = 'b24988ac-6180-42a0-ab88-20f7382dd24c'

var roleAssignmentCondition = '''
(
  (
    !(ActionMatches{'Microsoft.Authorization/roleAssignments/write'})
  )
  OR
  (
    @Request[Microsoft.Authorization/roleAssignments:RoleDefinitionId] ForAnyOfAllValues:GuidNotEquals {
      8e3af657-a8ff-443c-a75c-2fe8c4bcb635,
      18d7d88d-d35e-4fb5-a5c3-7773c20a72d9,
      f58310d9-a9f6-439a-9e8d-f62e7b41a168
    }
  )
)
AND
(
  (
    !(ActionMatches{'Microsoft.Authorization/roleAssignments/delete'})
  )
  OR
  (
    @Resource[Microsoft.Authorization/roleAssignments:RoleDefinitionId] ForAnyOfAllValues:GuidNotEquals {
      8e3af657-a8ff-443c-a75c-2fe8c4bcb635,
      18d7d88d-d35e-4fb5-a5c3-7773c20a72d9,
      f58310d9-a9f6-439a-9e8d-f62e7b41a168
    }
  )
)
'''

resource managedIdentityRoleDelegationAssignment 'Microsoft.Authorization/roleAssignments@2022-04-01' = {
  name: guid(resourceGroup().id, ownerRoleDefinitionId, managedIdentityName, 'role-assignment-delegation')
  properties: {
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', ownerRoleDefinitionId)
    principalId: managedIdentityPrincipalId
    principalType: 'ServicePrincipal'
    condition: roleAssignmentCondition
    conditionVersion: '2.0'
  }
}

resource contributorAssignments 'Microsoft.Authorization/roleEligibilityScheduleRequests@2022-04-01-preview' = [
  for contributor in contributorsEligible: {
    // #disable-next-line use-stable-resource-identifiers
    name: guid(resourceGroup().id, contributorRoleDefinitionId, contributor, 'eligible', deployment().name)
    properties: {
      principalId: contributor
      roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', contributorRoleDefinitionId)
      requestType: 'AdminAssign'
      justification: 'Provisioned by IaC deployment'
      scheduleInfo: scheduleInfo
    }
  }
]

output managedIdentityOwnerRoleAssignmentId string = managedIdentityRoleDelegationAssignment.id
output scheduledContributorInfo object = scheduleInfo
