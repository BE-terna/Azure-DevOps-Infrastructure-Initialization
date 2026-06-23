using './ResourceGroupManagedByDevOps.bicep'

param managedIdentityResourceGroupName = 'DevOpsAutomation'
param managedIdentityName = 'DevOpsAutomation-devOpsIdentity'
param targetResourceGroupName = 'DevTest'
param contributorsEligible = []
