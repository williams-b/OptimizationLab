targetScope = 'resourceGroup'

@description('Azure region for all resources.')
param location string

@description('Naming prefix used for deployed resources.')
@minLength(3)
@maxLength(12)
param namePrefix string

@description('Randomized suffix added to naming context to reduce naming collisions.')
@minLength(4)
@maxLength(6)
param randomizationSuffix string

@description('Administrator username for all Windows virtual machines.')
param adminUsername string

@description('Administrator password for all Windows virtual machines.')
@secure()
param adminPassword string

@description('CIDR block for the virtual network.')
param vnetAddressPrefix string

@description('CIDR block for the web subnet.')
param webSubnetPrefix string

@description('CIDR block for the data subnet.')
param dataSubnetPrefix string

@description('VM size for both web servers.')
param webVmSize string

@description('VM size for the SQL server VM.')
param sqlVmSize string

@description('Allow inbound RDP (3389) from this CIDR range.')
param rdpAllowedCidr string

var namingContext = '${namePrefix}-${randomizationSuffix}'

var webVmNames = [
  '${namingContext}-web-01'
  '${namingContext}-web-02'
]

var webComputerNames = [
  'web01'
  'web02'
]

var sqlVmName = '${namingContext}-sql-01'
var lbName = '${namingContext}-lb'

resource webNsg 'Microsoft.Network/networkSecurityGroups@2024-05-01' = {
  name: '${namingContext}-web-nsg'
  location: location
  properties: {
    securityRules: [
      {
        name: 'Allow-HTTP-From-Internet'
        properties: {
          priority: 100
          protocol: 'Tcp'
          access: 'Allow'
          direction: 'Inbound'
          sourceAddressPrefix: 'Internet'
          sourcePortRange: '*'
          destinationAddressPrefix: '*'
          destinationPortRange: '80'
        }
      }
      {
        name: 'Allow-RDP-From-Trusted-Range'
        properties: {
          priority: 110
          protocol: 'Tcp'
          access: 'Allow'
          direction: 'Inbound'
          sourceAddressPrefix: rdpAllowedCidr
          sourcePortRange: '*'
          destinationAddressPrefix: '*'
          destinationPortRange: '3389'
        }
      }
    ]
  }
}

resource sqlNsg 'Microsoft.Network/networkSecurityGroups@2024-05-01' = {
  name: '${namingContext}-sql-nsg'
  location: location
  properties: {
    securityRules: [
      {
        name: 'Allow-SQL-From-Web-Subnet'
        properties: {
          priority: 100
          protocol: 'Tcp'
          access: 'Allow'
          direction: 'Inbound'
          sourceAddressPrefix: webSubnetPrefix
          sourcePortRange: '*'
          destinationAddressPrefix: '*'
          destinationPortRange: '1433'
        }
      }
      {
        name: 'Allow-RDP-From-Trusted-Range'
        properties: {
          priority: 110
          protocol: 'Tcp'
          access: 'Allow'
          direction: 'Inbound'
          sourceAddressPrefix: rdpAllowedCidr
          sourcePortRange: '*'
          destinationAddressPrefix: '*'
          destinationPortRange: '3389'
        }
      }
    ]
  }
}

resource vnet 'Microsoft.Network/virtualNetworks@2024-05-01' = {
  name: '${namingContext}-vnet'
  location: location
  properties: {
    addressSpace: {
      addressPrefixes: [
        vnetAddressPrefix
      ]
    }
    subnets: [
      {
        name: 'web-subnet'
        properties: {
          addressPrefix: webSubnetPrefix
          networkSecurityGroup: {
            id: webNsg.id
          }
        }
      }
      {
        name: 'data-subnet'
        properties: {
          addressPrefix: dataSubnetPrefix
          networkSecurityGroup: {
            id: sqlNsg.id
          }
        }
      }
    ]
  }
}

resource loadBalancerPublicIp 'Microsoft.Network/publicIPAddresses@2024-05-01' = {
  name: '${namingContext}-lb-pip'
  location: location
  sku: {
    name: 'Standard'
  }
  properties: {
    publicIPAllocationMethod: 'Static'
  }
}

resource loadBalancer 'Microsoft.Network/loadBalancers@2024-05-01' = {
  name: lbName
  location: location
  sku: {
    name: 'Standard'
  }
  properties: {
    frontendIPConfigurations: [
      {
        name: 'public-frontend'
        properties: {
          publicIPAddress: {
            id: loadBalancerPublicIp.id
          }
        }
      }
    ]
    backendAddressPools: [
      {
        name: 'web-backend-pool'
      }
    ]
    probes: [
      {
        name: 'http-probe'
        properties: {
          protocol: 'Tcp'
          port: 80
          intervalInSeconds: 5
          numberOfProbes: 2
        }
      }
    ]
    loadBalancingRules: [
      {
        name: 'http-rule'
        properties: {
          protocol: 'Tcp'
          frontendPort: 80
          backendPort: 80
          enableFloatingIP: false
          idleTimeoutInMinutes: 4
          loadDistribution: 'Default'
          disableOutboundSnat: false
          frontendIPConfiguration: {
            id: resourceId('Microsoft.Network/loadBalancers/frontendIPConfigurations', lbName, 'public-frontend')
          }
          backendAddressPool: {
            id: resourceId('Microsoft.Network/loadBalancers/backendAddressPools', lbName, 'web-backend-pool')
          }
          probe: {
            id: resourceId('Microsoft.Network/loadBalancers/probes', lbName, 'http-probe')
          }
        }
      }
    ]
  }
}

resource webAvailabilitySet 'Microsoft.Compute/availabilitySets@2024-07-01' = {
  name: '${namingContext}-web-avset'
  location: location
  sku: {
    name: 'Aligned'
  }
  properties: {
    platformFaultDomainCount: 2
    platformUpdateDomainCount: 5
  }
}

resource webNics 'Microsoft.Network/networkInterfaces@2024-05-01' = [for (vmName, i) in webVmNames: {
  name: '${vmName}-nic'
  location: location
  properties: {
    ipConfigurations: [
      {
        name: 'ipconfig1'
        properties: {
          subnet: {
            id: '${vnet.id}/subnets/web-subnet'
          }
          privateIPAllocationMethod: 'Dynamic'
          loadBalancerBackendAddressPools: [
            {
              id: resourceId('Microsoft.Network/loadBalancers/backendAddressPools', lbName, 'web-backend-pool')
            }
          ]
        }
      }
    ]
  }
}]

resource webVms 'Microsoft.Compute/virtualMachines@2024-07-01' = [for (vmName, i) in webVmNames: {
  name: vmName
  location: location
  properties: {
    hardwareProfile: {
      vmSize: webVmSize
    }
    availabilitySet: {
      id: webAvailabilitySet.id
    }
    osProfile: {
      computerName: webComputerNames[i]
      adminUsername: adminUsername
      adminPassword: adminPassword
      windowsConfiguration: {
        provisionVMAgent: true
        enableAutomaticUpdates: true
      }
    }
    storageProfile: {
      imageReference: {
        publisher: 'MicrosoftWindowsServer'
        offer: 'WindowsServer'
        sku: '2022-datacenter'
        version: 'latest'
      }
      osDisk: {
        createOption: 'FromImage'
        managedDisk: {
          storageAccountType: 'StandardSSD_LRS'
        }
      }
    }
    networkProfile: {
      networkInterfaces: [
        {
          id: webNics[i].id
        }
      ]
    }
    diagnosticsProfile: {
      bootDiagnostics: {
        enabled: true
      }
    }
  }
}]

resource iisExtensions 'Microsoft.Compute/virtualMachines/extensions@2024-07-01' = [for (vmName, i) in webVmNames: {
  parent: webVms[i]
  name: 'install-iis'
  location: location
  properties: {
    publisher: 'Microsoft.Compute'
    type: 'CustomScriptExtension'
    typeHandlerVersion: '1.10'
    autoUpgradeMinorVersion: true
    protectedSettings: {
      commandToExecute: 'powershell -ExecutionPolicy Unrestricted -Command "Install-WindowsFeature -Name Web-Server -IncludeManagementTools; Set-Content -Path C:\\inetpub\\wwwroot\\index.html -Value ${vmName}"'
    }
  }
}]

resource sqlNic 'Microsoft.Network/networkInterfaces@2024-05-01' = {
  name: '${sqlVmName}-nic'
  location: location
  properties: {
    ipConfigurations: [
      {
        name: 'ipconfig1'
        properties: {
          subnet: {
            id: '${vnet.id}/subnets/data-subnet'
          }
          privateIPAllocationMethod: 'Dynamic'
        }
      }
    ]
  }
}

resource sqlVm 'Microsoft.Compute/virtualMachines@2024-07-01' = {
  name: sqlVmName
  location: location
  properties: {
    hardwareProfile: {
      vmSize: sqlVmSize
    }
    osProfile: {
      computerName: 'sql01'
      adminUsername: adminUsername
      adminPassword: adminPassword
      windowsConfiguration: {
        provisionVMAgent: true
        enableAutomaticUpdates: true
      }
    }
    storageProfile: {
      imageReference: {
        publisher: 'MicrosoftSQLServer'
        offer: 'sql2019-ws2022'
        sku: 'sqldev'
        version: 'latest'
      }
      osDisk: {
        createOption: 'FromImage'
        managedDisk: {
          storageAccountType: 'StandardSSD_LRS'
        }
      }
      dataDisks: [
        {
          lun: 0
          createOption: 'Empty'
          diskSizeGB: 128
          managedDisk: {
            storageAccountType: 'StandardSSD_LRS'
          }
        }
      ]
    }
    networkProfile: {
      networkInterfaces: [
        {
          id: sqlNic.id
        }
      ]
    }
    diagnosticsProfile: {
      bootDiagnostics: {
        enabled: true
      }
    }
  }
}

output loadBalancerPublicIp string = loadBalancerPublicIp.properties.ipAddress
output webVirtualMachineNames array = webVmNames
output sqlVirtualMachineName string = sqlVm.name
