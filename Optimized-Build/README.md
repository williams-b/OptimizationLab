# Optimized Build - Cost-Optimized PaaS Deployment

This stack deploys a cost-optimized, demand-responsive PaaS architecture:

- New resource group (subscription-scope deployment)
- App Service Plan + Web App
- Autoscale settings based on CPU percentage
- Azure SQL logical server + Azure SQL Database (Serverless)

## Files

- `main-optimized.bicep`: Subscription-scope entry template
- `optimized-infra.bicep`: Resource-group-scope PaaS resources
- `main-optimized.bicepparam`: Lab defaults for cost optimization

## Naming Uniqueness (Suffix)

- This deployment appends a random suffix to the naming context using `randomizationSuffix`.
- Default behavior uses a generated 4-character value in `main-optimized.bicepparam`.
- Resulting names follow the pattern `<namePrefix>-<randomizationSuffix>-<resource>`, for example `wacostopt-a1b2-app`.
- To keep names predictable for a classroom demo, set `randomizationSuffix` manually in `main-optimized.bicepparam`.

## Cost Optimization Features

- SQL Database Serverless (`GP_S_Gen5`) with auto-pause
- App Service starts at one instance and scales out only on demand
- Scale-in rule reduces instances when sustained CPU is low

## Deploy

1. Authenticate and set subscription:

```bash
az login
az account set --subscription "<SUBSCRIPTION_ID_OR_NAME>"
```

1. Set SQL admin password environment variable:

```bash
# PowerShell
$env:LAB_SQL_ADMIN_PASSWORD = "Use-A-Strong-Password!123"
```

1. Deploy:

```bash
az deployment sub create \
  --name wa-costlab-paas \
  --location westus2 \
  --template-file main-optimized.bicep \
  --parameters main-optimized.bicepparam
```

If your subscription cannot provision Azure SQL in `westus2`, set `sqlLocation` in `main-optimized.bicepparam` (default is `eastus2`) or override at deploy time:

```bash
az deployment sub create \
  --name wa-costlab-paas \
  --location westus2 \
  --template-file main-optimized.bicep \
  --parameters main-optimized.bicepparam sqlLocation=eastus2
```

Known working fallback for this lab subscription:

```bash
az deployment sub create \
  --name wa-costlab-paas-r2 \
  --location westus2 \
  --template-file main-optimized.bicep \
  --parameters main-optimized.bicepparam \
  --parameters sqlLocation=centralus randomizationSuffix=ct01
```

## Notes

- Basic App Service SKU is used to keep baseline cost low for classroom labs.
- For production-like behavior, consider Premium v3 or Elastic Premium with stronger scaling behavior.
- Add private endpoints and disable public SQL access for hardened environments.
