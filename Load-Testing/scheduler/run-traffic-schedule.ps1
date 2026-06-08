param(
    [Parameter(Mandatory = $false)]
    [ValidateSet('iaas', 'paas', 'both')]
    [string]$Target = 'both',

    [Parameter(Mandatory = $false)]
    [string]$IaasBaseUrl,

    [Parameter(Mandatory = $false)]
    [string]$PaasBaseUrl,

    [Parameter(Mandatory = $false)]
    [double]$CompressionFactor = 1,

    [Parameter(Mandatory = $false)]
    [double]$ThinkTimeMin = 1,

    [Parameter(Mandatory = $false)]
    [double]$ThinkTimeMax = 3
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$scriptRoot = Split-Path -Parent $PSCommandPath
$k6Folder = Join-Path $scriptRoot '..\k6'
$iaasScript = Join-Path $k6Folder 'iaas-load.js'
$paasScript = Join-Path $k6Folder 'paas-load.js'

function Assert-K6Installed {
    if (-not (Get-Command k6 -ErrorAction SilentlyContinue)) {
        throw 'k6 is not installed or is not available on PATH.'
    }
}

function Invoke-K6Profile {
    param(
        [Parameter(Mandatory = $true)]
        [string]$ScriptPath,

        [Parameter(Mandatory = $true)]
        [string]$BaseUrl,

        [Parameter(Mandatory = $true)]
        [string]$Profile,

        [Parameter(Mandatory = $true)]
        [string]$TargetName
    )

    Write-Host "Running profile '$Profile' for target '$TargetName' against $BaseUrl"

    $env:BASE_URL = $BaseUrl
    $env:PROFILE = $Profile
    $env:TARGET_NAME = $TargetName
    $env:COMPRESSION_FACTOR = [string]$CompressionFactor
    $env:THINK_TIME_MIN = [string]$ThinkTimeMin
    $env:THINK_TIME_MAX = [string]$ThinkTimeMax

    & k6 run $ScriptPath

    if ($LASTEXITCODE -ne 0) {
        throw "k6 failed for profile '$Profile' on target '$TargetName'."
    }
}

function Run-Schedule {
    param(
        [Parameter(Mandatory = $true)]
        [string]$ScriptPath,

        [Parameter(Mandatory = $true)]
        [string]$BaseUrl,

        [Parameter(Mandatory = $true)]
        [string]$TargetName
    )

    Invoke-K6Profile -ScriptPath $ScriptPath -BaseUrl $BaseUrl -Profile 'morning' -TargetName $TargetName
    Invoke-K6Profile -ScriptPath $ScriptPath -BaseUrl $BaseUrl -Profile 'flash' -TargetName $TargetName
    Invoke-K6Profile -ScriptPath $ScriptPath -BaseUrl $BaseUrl -Profile 'evening' -TargetName $TargetName
}

Assert-K6Installed

if ($Target -eq 'iaas' -or $Target -eq 'both') {
    if ([string]::IsNullOrWhiteSpace($IaasBaseUrl)) {
        throw 'IaasBaseUrl is required when Target is iaas or both.'
    }

    Run-Schedule -ScriptPath $iaasScript -BaseUrl $IaasBaseUrl -TargetName 'iaas'
}

if ($Target -eq 'paas' -or $Target -eq 'both') {
    if ([string]::IsNullOrWhiteSpace($PaasBaseUrl)) {
        throw 'PaasBaseUrl is required when Target is paas or both.'
    }

    Run-Schedule -ScriptPath $paasScript -BaseUrl $PaasBaseUrl -TargetName 'paas'
}

Write-Host 'Traffic schedule completed successfully.'
