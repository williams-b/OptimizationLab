using './main-optimized.bicep'

param resourceGroupName = 'rg-wa-costlab-optimized-demo'
param location = 'westus2'
param sqlLocation = 'centralus'
param namePrefix = 'wacostopt'
param randomizationSuffix = take(uniqueString(resourceGroupName, location), 4)

param sqlAdminLogin = 'sqladminuser'
param sqlAdminPassword = readEnvironmentVariable('LAB_SQL_ADMIN_PASSWORD', 'ChangeMe-Immediately!123')

// Basic tier keeps baseline cost low and supports autoscale settings with manual/metric rules.
param appServiceSkuName = 'B1'

// Serverless SKU for SQL Database auto-scaling and auto-pausing in low demand periods.
param sqlDbSkuName = 'GP_S_Gen5'
param sqlDbMaxSizeBytes = 34359738368
param sqlAutoPauseEnabled = true
param sqlAutoPauseDelayMinutes = 60
param sqlMinVcores = 1
param sqlMaxVcores = 2

param autoscaleMinInstances = 1
param autoscaleMaxInstances = 5
param scaleOutCpuThreshold = 65
param scaleInCpuThreshold = 35
