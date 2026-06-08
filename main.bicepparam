using './main.bicep'

param resourceGroupName = 'rg-wa-costlab-demo'
param location = 'westus2'
param namePrefix = 'wacostlab'
param randomizationSuffix = take(uniqueString(resourceGroupName, location), 4)
param adminUsername = 'azureadmin'
param adminPassword = readEnvironmentVariable('LAB_ADMIN_PASSWORD', 'ChangeMe-Immediately!123')

param vnetAddressPrefix = '10.20.0.0/16'
param webSubnetPrefix = '10.20.1.0/24'
param dataSubnetPrefix = '10.20.2.0/24'

// Requested default size for both web and SQL VMs
param webVmSize = 'Standard_A2_v2'
param sqlVmSize = 'Standard_D2_v2'

// Restrict this to your own public IP range before running deployment.
param rdpAllowedCidr = '0.0.0.0/0'
