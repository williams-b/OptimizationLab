targetScope = 'subscription'

@description('Resource group name for the lab deployment.')
param resourceGroupName string = 'rg-wa-costlab'

@description('Azure region for all resources.')
param location string = 'westus2'

@description('Naming prefix used for deployed resources.')
@minLength(3)
@maxLength(12)
param namePrefix string = 'wacostlab'

@description('Randomized suffix added to resource naming context to reduce naming collisions.')
@minLength(4)
@maxLength(6)
param randomizationSuffix string = take(uniqueString(subscription().id, resourceGroupName, deployment().name), 4)

@description('Administrator username for the Windows virtual machines.')
param adminUsername string = 'azureadmin'

@description('Administrator password for the Windows virtual machines.')
@secure()
param adminPassword string

@description('CIDR block for the virtual network.')
param vnetAddressPrefix string = '10.20.0.0/16'

@description('CIDR block for the web subnet.')
param webSubnetPrefix string = '10.20.1.0/24'

@description('CIDR block for the data subnet.')
param dataSubnetPrefix string = '10.20.2.0/24'

@description('VM size for both web servers.')
param webVmSize string = 'Standard_A2_v2'

@description('VM size for the SQL server VM.')
param sqlVmSize string = 'Standard_D2_v2'

@description('Allow inbound RDP (3389) from this CIDR range. Use a narrow trusted range for labs.')
param rdpAllowedCidr string = '0.0.0.0/0'

resource labResourceGroup 'Microsoft.Resources/resourceGroups@2024-03-01' = {
  name: resourceGroupName
  location: location
}

module labInfra './lab-infra.bicep' = {
  scope: labResourceGroup
  params: {
    location: location
    namePrefix: namePrefix
    randomizationSuffix: randomizationSuffix
    adminUsername: adminUsername
    adminPassword: adminPassword
    vnetAddressPrefix: vnetAddressPrefix
    webSubnetPrefix: webSubnetPrefix
    dataSubnetPrefix: dataSubnetPrefix
    webVmSize: webVmSize
    sqlVmSize: sqlVmSize
    rdpAllowedCidr: rdpAllowedCidr
  }
}

output loadBalancerPublicIp string = labInfra.outputs.loadBalancerPublicIp
output webVirtualMachineNames array = labInfra.outputs.webVirtualMachineNames
output sqlVirtualMachineName string = labInfra.outputs.sqlVirtualMachineName
