targetScope = 'subscription'

@description('Resource group name for the optimized PaaS deployment.')
param resourceGroupName string = 'rg-wa-costlab-optimized'

@description('Azure region for all resources.')
param location string = 'westus2'

@description('Azure region for SQL resources. Defaults to the main deployment location.')
param sqlLocation string = location

@description('Naming prefix used for deployed resources.')
@minLength(3)
@maxLength(12)
param namePrefix string = 'wacostopt'

@description('Randomized suffix added to resource naming context to reduce naming collisions.')
@minLength(4)
@maxLength(6)
param randomizationSuffix string = take(uniqueString(subscription().id, resourceGroupName, deployment().name), 4)

@description('Administrator username for SQL logical server.')
param sqlAdminLogin string = 'sqladminuser'

@description('Administrator password for SQL logical server.')
@secure()
param sqlAdminPassword string

@description('App Service plan SKU for baseline low demand.')
param appServiceSkuName string = 'B1'

@description('Azure SQL Database SKU name (General Purpose Serverless Gen5).')
param sqlDbSkuName string = 'GP_S_Gen5'

@description('Azure SQL Database max size in bytes.')
param sqlDbMaxSizeBytes int = 34359738368

@description('Enable SQL Serverless auto-pause for low-demand cost optimization.')
param sqlAutoPauseEnabled bool = true

@description('SQL Serverless auto-pause delay in minutes (minimum 60).')
@minValue(60)
param sqlAutoPauseDelayMinutes int = 60

@description('Minimum vCores for SQL Serverless compute.')
param sqlMinVcores int = 1

@description('Maximum vCores for SQL Serverless compute.')
param sqlMaxVcores int = 2

@description('App Service autoscale minimum instance count.')
@minValue(1)
param autoscaleMinInstances int = 1

@description('App Service autoscale maximum instance count.')
@minValue(1)
param autoscaleMaxInstances int = 5

@description('CPU percentage that triggers scale-out.')
@minValue(10)
@maxValue(95)
param scaleOutCpuThreshold int = 65

@description('CPU percentage that triggers scale-in.')
@minValue(5)
@maxValue(90)
param scaleInCpuThreshold int = 35

resource optimizedResourceGroup 'Microsoft.Resources/resourceGroups@2024-03-01' = {
  name: resourceGroupName
  location: location
}

module optimizedInfra './optimized-infra.bicep' = {
  scope: optimizedResourceGroup
  params: {
    location: location
    sqlLocation: sqlLocation
    namePrefix: namePrefix
    randomizationSuffix: randomizationSuffix
    sqlAdminLogin: sqlAdminLogin
    sqlAdminPassword: sqlAdminPassword
    appServiceSkuName: appServiceSkuName
    sqlDbSkuName: sqlDbSkuName
    sqlDbMaxSizeBytes: sqlDbMaxSizeBytes
    sqlAutoPauseEnabled: sqlAutoPauseEnabled
    sqlAutoPauseDelayMinutes: sqlAutoPauseDelayMinutes
    sqlMinVcores: sqlMinVcores
    sqlMaxVcores: sqlMaxVcores
    autoscaleMinInstances: autoscaleMinInstances
    autoscaleMaxInstances: autoscaleMaxInstances
    scaleOutCpuThreshold: scaleOutCpuThreshold
    scaleInCpuThreshold: scaleInCpuThreshold
  }
}

output appUrl string = optimizedInfra.outputs.appUrl
output sqlServerName string = optimizedInfra.outputs.sqlServerName
output sqlDatabaseName string = optimizedInfra.outputs.sqlDatabaseName
