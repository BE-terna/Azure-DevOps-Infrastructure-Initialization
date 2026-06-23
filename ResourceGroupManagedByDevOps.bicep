targetScope = 'subscription'

@description('Name of the resource group to create for the DevOps managed identity.')
param managedIdentityResourceGroupName string

@description('Name of the user-assigned managed identity used by DevOps pipelines.')
param managedIdentityName string = '${managedIdentityResourceGroupName}-devOpsIdentity'

@description('Name of the target resource group to create and manage through DevOps automation.')
param targetResourceGroupName string

@description('Azure region for the created resource groups.')
param location string = 'westeurope'

@description('Optional tags applied to both created resource groups.')
param resourceGroupTags object = {}

@description('Optional flag to lock the managed identity from deletion. Lock is created only when federated credential is configured.')
param managedIdentityLockDelete bool = true

@description('Optional list of users/groups that should be eligible for the Contributor role on the managed resource group.')
param contributorsEligible string[] = []

@description('ISO 8601 duration for Contributor eligibility. Must comply with the applicable PIM expiration policy.')
param contributorEligibilityDuration string = 'P180D'

@description('Optional federated credential name. Leave empty to skip creation.')
param federatedCredentialName string = ''

@description('Optional federated credential token issuer URL, for example https://vstoken.dev.azure.com/<organization-guid>.')
param federatedCredentialIssuer string = ''

@description('Optional federated credential subject claim, for example sc://org/project/service-connection.')
param federatedCredentialSubject string = ''

@description('Optional federated credential audiences. Defaults to api://AzureADTokenExchange when empty.')
param federatedCredentialAudiences string[] = []

var shouldCreateFederatedCredential = !empty(federatedCredentialName) && !empty(federatedCredentialIssuer) && !empty(federatedCredentialSubject)

var resolvedFederatedAudiences = length(federatedCredentialAudiences) > 0
  ? federatedCredentialAudiences
  : [
      'api://AzureADTokenExchange'
    ]

resource managedIdentityResourceGroup 'Microsoft.Resources/resourceGroups@2024-03-01' = {
  name: managedIdentityResourceGroupName
  location: location
  tags: resourceGroupTags
}

resource managedResourceGroup 'Microsoft.Resources/resourceGroups@2024-03-01' = {
  name: targetResourceGroupName
  location: location
  tags: resourceGroupTags
}

module managedIdentitySetup './Module-managedIdentity.bicep' = {
  scope: managedIdentityResourceGroup
  name: '${deployment().name}-managedIdentity'
  params: {
    managedIdentityName: managedIdentityName
    managedIdentityLockDelete: managedIdentityLockDelete
    federatedCredentialName: federatedCredentialName
    federatedCredentialIssuer: federatedCredentialIssuer
    federatedCredentialSubject: federatedCredentialSubject
    federatedCredentialAudiences: resolvedFederatedAudiences
  }
}

module delegatedPermissions './Module-delegatedPermissions.bicep' = {
  scope: managedResourceGroup
  name: '${deployment().name}-delegatedPermissions'
  params: {
    managedIdentityName: managedIdentityName
    managedIdentityPrincipalId: managedIdentitySetup.outputs.principalId
    contributorsEligible: contributorsEligible
    contributorEligibilityDuration: contributorEligibilityDuration
  }
}

output identityResourceId string = managedIdentitySetup.outputs.resourceId
output identityClientId string = managedIdentitySetup.outputs.clientId
output identityPrincipalId string = managedIdentitySetup.outputs.principalId
output federatedCredentialName string = shouldCreateFederatedCredential ? managedIdentitySetup.outputs.federatedCredentialName : ''
output managedResourceGroupId string = managedResourceGroup.id
output scheduledContributorInfo object = delegatedPermissions.outputs.scheduledContributorInfo
