# Azure Cost Optimization Lab (IaaS Baseline)

This Bicep solution deploys:

- A new resource group (subscription-scope deployment)
- A virtual network with two subnets (`web-subnet` and `data-subnet`)
- A public Standard Load Balancer
- Two Windows Server VMs for IIS web hosting behind the load balancer
- One Windows Server VM with SQL Server Developer image for database hosting

## Files

- `main.bicep`: Subscription-scope entry template that creates the resource group and calls the module
- `lab-infra.bicep`: Resource-group-scope infrastructure
- `main.bicepparam`: Default lab parameters

## Naming Uniqueness (Suffix)

- This deployment appends a random suffix to the naming context using `randomizationSuffix`.
- Default behavior uses a generated 4-character value in `main.bicepparam`.
- Resulting names follow the pattern `<namePrefix>-<randomizationSuffix>-<resource>`, for example `wacostlab-a1b2-lb`.
- To keep names predictable for a classroom demo, set `randomizationSuffix` manually in `main.bicepparam`.

## Deploy

1. Sign in and select subscription:

```bash
az login
az account set --subscription "<SUBSCRIPTION_ID_OR_NAME>"
```

1. Set the VM admin password environment variable (recommended):

```bash
# PowerShell
$env:LAB_ADMIN_PASSWORD = "Use-A-Strong-Password!123"
```

1. Deploy from this folder:

```bash
az deployment sub create \
  --name wa-costlab-iaas \
  --location westus2 \
  --template-file main.bicep \
  --parameters main.bicepparam
```

## Post-deployment notes

- IIS is installed automatically on both web VMs using Custom Script Extension.
- The default `rdpAllowedCidr` in `main.bicepparam` is open (`0.0.0.0/0`) for lab convenience. Restrict it before production/demo use.
- SQL Server is provided by the SQL Server on Windows image (`sqldev-gen2`) on the dedicated SQL VM.

## Troubleshooting

**VM size not available in any region:**

- Check Azure quota: `az compute vm list-usage --location <region>` to see if you have capacity.
- If quota is exhausted, request a quota increase via Azure Portal or use the **Optimized-Build (PaaS)** deployment instead, which does not require VM capacity.
- Current defaults use older generations (A2_v2, D2_v2) with near-universal availability.
- To try other regions: change `location` in `main.bicepparam` to `northcentralus`, `southcentralus`, or `canadacentral`.
