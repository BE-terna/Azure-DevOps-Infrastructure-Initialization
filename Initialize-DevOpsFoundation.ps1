[CmdletBinding()]
param (
  [string]$Location = 'westeurope',
  [System.IO.FileInfo]$TemplateFile = 'ResourceGroupManagedByDevOps.bicep',
  [System.IO.FileInfo]$ParametersFile = 'ResourceGroupManagedByDevOps.bicepparam',
  [string]$DeploymentName = "Initialization-$(Get-Date -Format 'yyyyMMddHHmmss')"
)

$deploymentJson = az deployment sub create `
  --location $Location `
  --template-file $TemplateFile `
  --parameters $ParametersFile `
  --name $DeploymentName `
  --output json

$deployment = $deploymentJson | ConvertFrom-Json -AsHashtable
$outputs = $deployment.properties.outputs

Write-Output $outputs
