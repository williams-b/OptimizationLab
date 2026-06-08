# Get Web App Info

Use these steps to retrieve your deployed Web App URL and set it for load testing in PowerShell.

## Prerequisites

1. You are logged in with Azure CLI.
2. You are targeting the correct subscription.
3. The optimized deployment already succeeded.

## Step 1: Get Web App URL

Run this command:

    az webapp show --resource-group rg-wa-costlab-optimized-demo --name wacostopt-ct01-app --query defaultHostName -o tsv

Expected output is a host name similar to:

    wacostopt-ct01-app.azurewebsites.net

## Step 2: Set URL To A PowerShell Variable

Run:

    $webAppUrl = "https://$(az webapp show --resource-group rg-wa-costlab-optimized-demo --name wacostopt-ct01-app --query defaultHostName -o tsv)"

Verify:

    $webAppUrl

## Step 3: Set URL As BASE_URL For K6

Run:

    $env:BASE_URL = $webAppUrl

Verify:

    $env:BASE_URL

## Optional: Discover Web App Name First

If you do not want to hardcode the app name, list all apps in the resource group:

    az webapp list --resource-group rg-wa-costlab-optimized-demo --query "[].{name:name,url:defaultHostName}" -o table

Then replace the app name in Step 1 and Step 2 with the one you want.
