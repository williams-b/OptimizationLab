# K6 Load Generation And Traffic Scheduling

This package provides enterprise-style load generation for both lab deployment scenarios:

- IaaS baseline deployment (load balancer endpoint)
- Optimized PaaS deployment (web app endpoint)

It includes:

- K6 scripts compatible with local execution and Azure Load Testing
- A scheduler script that runs realistic traffic windows:
  - Morning traffic ramp
  - Flash sale spike
  - Evening slowdown

## Files

- k6/iaas-load.js: Load profile for the baseline IaaS web endpoint
- k6/paas-load.js: Load profile for the optimized PaaS web endpoint
- k6/shared.js: Shared K6 logic, checks, thresholds, and env handling
- k6/trafficProfiles.js: Stage definitions for morning, flash, evening, and full-day
- scheduler/run-traffic-schedule.ps1: Automated profile runner for one or both targets

## Quick Start

1. Install K6 and verify it is on PATH.

1. Get deployment endpoints:

- IaaS: load balancer public IP from deployment outputs
- PaaS: app URL from deployment outputs

1. Run one profile locally.

Example IaaS morning traffic:

k6 run --env BASE_URL=http://<IAAS_LB_IP> --env PROFILE=morning --env TARGET_NAME=iaas Load-Testing/k6/iaas-load.js

Example PaaS flash spike:

k6 run --env BASE_URL=https://<PAAS_APP_URL> --env PROFILE=flash --env TARGET_NAME=paas Load-Testing/k6/paas-load.js

## Automated Traffic Scheduler

Run all three traffic windows in sequence.

PaaS only:

pwsh ./Load-Testing/scheduler/run-traffic-schedule.ps1 -Target paas -PaasBaseUrl https://<PAAS_APP_URL>

IaaS only:

pwsh ./Load-Testing/scheduler/run-traffic-schedule.ps1 -Target iaas -IaasBaseUrl http://<IAAS_LB_IP>

Both targets:

pwsh ./Load-Testing/scheduler/run-traffic-schedule.ps1 -Target both -IaasBaseUrl http://<IAAS_LB_IP> -PaasBaseUrl https://<PAAS_APP_URL>

Compressed demo mode (faster execution):

pwsh ./Load-Testing/scheduler/run-traffic-schedule.ps1 -Target both -IaasBaseUrl http://<IAAS_LB_IP> -PaasBaseUrl https://<PAAS_APP_URL> -CompressionFactor 10

## Azure Load Testing (Enterprise Realism)

These K6 scripts can be uploaded directly into Azure Load Testing test definitions.

Recommended setup for level-300 demos:

- Create separate tests for IaaS and PaaS scripts
- Parameterize BASE_URL, PROFILE, and TARGET_NAME
- Run PROFILE as fullDay for full-cycle tests
- Wire metrics to Azure Monitor and dashboards
- Schedule recurring test runs to simulate business cycles

## Profile Definitions

- morning: gradual ramp from low to medium volume
- flash: rapid spike and short sustain at high concurrency
- evening: controlled traffic reduction to low steady state
- fullDay: combined morning + flash + evening in one run
