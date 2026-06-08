targetScope = 'resourceGroup'

@description('Azure region for all resources.')
param location string

@description('Azure region for SQL resources.')
param sqlLocation string

@description('Naming prefix used for deployed resources.')
@minLength(3)
@maxLength(12)
param namePrefix string

@description('Randomized suffix added to naming context to reduce naming collisions.')
@minLength(4)
@maxLength(6)
param randomizationSuffix string

@description('Administrator username for SQL logical server.')
param sqlAdminLogin string

@description('Administrator password for SQL logical server.')
@secure()
param sqlAdminPassword string

@description('App Service plan SKU for baseline low demand.')
param appServiceSkuName string

@description('Azure SQL Database SKU name.')
param sqlDbSkuName string

@description('Azure SQL Database max size in bytes.')
param sqlDbMaxSizeBytes int

@description('Enable SQL Serverless auto-pause for low-demand cost optimization.')
param sqlAutoPauseEnabled bool

@description('SQL Serverless auto-pause delay in minutes.')
@minValue(60)
param sqlAutoPauseDelayMinutes int

@description('Minimum vCores for SQL Serverless compute.')
param sqlMinVcores int

@description('Maximum vCores for SQL Serverless compute.')
param sqlMaxVcores int

@description('App Service autoscale minimum instance count.')
@minValue(1)
param autoscaleMinInstances int

@description('App Service autoscale maximum instance count.')
@minValue(1)
param autoscaleMaxInstances int

@description('CPU percentage that triggers scale-out.')
@minValue(10)
@maxValue(95)
param scaleOutCpuThreshold int

@description('CPU percentage that triggers scale-in.')
@minValue(5)
@maxValue(90)
param scaleInCpuThreshold int

var namingContext = '${namePrefix}-${randomizationSuffix}'
var sqlServerName = '${namingContext}-sql'
var sqlDatabaseName = '${namingContext}-appdb'
var appServicePlanName = '${namingContext}-asp'
var webAppName = '${namingContext}-app'
var autoscaleName = '${namingContext}-autoscale'

resource appServicePlan 'Microsoft.Web/serverfarms@2024-04-01' = {
  name: appServicePlanName
  location: location
  sku: {
    name: appServiceSkuName
    tier: 'Basic'
    size: appServiceSkuName
    capacity: autoscaleMinInstances
  }
  kind: 'app'
  properties: {
    reserved: false
    perSiteScaling: false
    elasticScaleEnabled: false
    zoneRedundant: false
  }
}

resource webApp 'Microsoft.Web/sites@2024-04-01' = {
  name: webAppName
  location: location
  kind: 'app'
  properties: {
    serverFarmId: appServicePlan.id
    httpsOnly: true
    siteConfig: {
      alwaysOn: false
      minTlsVersion: '1.2'
      ftpsState: 'Disabled'
      appSettings: [
        {
          name: 'WEBSITE_RUN_FROM_PACKAGE'
          value: '1'
        }
      ]
    }
  }
}

resource sqlServer 'Microsoft.Sql/servers@2023-08-01-preview' = {
  name: sqlServerName
  location: sqlLocation
  properties: {
    administratorLogin: sqlAdminLogin
    administratorLoginPassword: sqlAdminPassword
    version: '12.0'
    minimalTlsVersion: '1.2'
    publicNetworkAccess: 'Enabled'
    restrictOutboundNetworkAccess: 'Disabled'
  }
}

resource sqlDb 'Microsoft.Sql/servers/databases@2023-08-01-preview' = {
  parent: sqlServer
  name: sqlDatabaseName
  location: sqlLocation
  sku: {
    name: sqlDbSkuName
    tier: 'GeneralPurpose'
    capacity: sqlMaxVcores
  }
  properties: {
    collation: 'SQL_Latin1_General_CP1_CI_AS'
    maxSizeBytes: sqlDbMaxSizeBytes
    zoneRedundant: false
    autoPauseDelay: sqlAutoPauseEnabled ? sqlAutoPauseDelayMinutes : -1
    minCapacity: sqlMinVcores
  }
}

resource sqlAllowAzureServices 'Microsoft.Sql/servers/firewallRules@2023-08-01-preview' = {
  parent: sqlServer
  name: 'AllowAzureServices'
  properties: {
    startIpAddress: '0.0.0.0'
    endIpAddress: '0.0.0.0'
  }
}

resource sqlAuditingSettings 'Microsoft.Sql/servers/auditingSettings@2023-08-01-preview' = {
  parent: sqlServer
  name: 'default'
  properties: {
    state: 'Disabled'
    isAzureMonitorTargetEnabled: false
  }
}

resource autoscaleSetting 'Microsoft.Insights/autoscalesettings@2022-10-01' = {
  name: autoscaleName
  location: location
  properties: {
    enabled: true
    targetResourceUri: appServicePlan.id
    profiles: [
      {
        name: 'default-cpu-profile'
        capacity: {
          minimum: string(autoscaleMinInstances)
          maximum: string(autoscaleMaxInstances)
          default: string(autoscaleMinInstances)
        }
        rules: [
          {
            metricTrigger: {
              metricName: 'CpuPercentage'
              metricResourceUri: appServicePlan.id
              timeGrain: 'PT1M'
              statistic: 'Average'
              timeWindow: 'PT10M'
              timeAggregation: 'Average'
              operator: 'GreaterThan'
              threshold: scaleOutCpuThreshold
            }
            scaleAction: {
              direction: 'Increase'
              type: 'ChangeCount'
              value: '1'
              cooldown: 'PT5M'
            }
          }
          {
            metricTrigger: {
              metricName: 'CpuPercentage'
              metricResourceUri: appServicePlan.id
              timeGrain: 'PT1M'
              statistic: 'Average'
              timeWindow: 'PT15M'
              timeAggregation: 'Average'
              operator: 'LessThan'
              threshold: scaleInCpuThreshold
            }
            scaleAction: {
              direction: 'Decrease'
              type: 'ChangeCount'
              value: '1'
              cooldown: 'PT10M'
            }
          }
        ]
      }
    ]
    notifications: []
  }
}

output appUrl string = 'https://${webApp.properties.defaultHostName}'
output sqlServerName string = sqlServer.name
output sqlDatabaseName string = sqlDb.name
