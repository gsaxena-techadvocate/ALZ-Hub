#Requires -Version 5.1
<#
.SYNOPSIS
    Interactive wrapper for the ALZ-Hub Terraform deployment.

.DESCRIPTION
    Prompts for:
      1. Deployment mode     — single-region or multi-region
      2. Deployment scope    — Hub only | Identity only | Hub + Identity
      3. Identity sub ID     — prompted when identity scope is selected

    "Identity only" targets module.identity_spoke exclusively — hub resources
    are not re-evaluated, making it safe for post-hub identity additions.

.PARAMETER Action
    Terraform action to run: plan | apply | destroy. Defaults to "plan".

.PARAMETER AutoApprove
    Skip the Terraform interactive approval prompt (adds -auto-approve).

.EXAMPLE
    .\deploy.ps1
    .\deploy.ps1 -Action apply
    .\deploy.ps1 -Action apply -AutoApprove
#>
param(
    [ValidateSet("plan", "apply", "destroy")]
    [string]$Action = "plan",

    [switch]$AutoApprove
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$ScriptRoot = $PSScriptRoot

# ── Helper ────────────────────────────────────────────────────────────────────
function Read-ValidatedInput {
    param([string]$Prompt, [string[]]$Valid)
    do {
        $v = (Read-Host $Prompt).Trim().ToUpper()
    } while ($v -notin $Valid)
    return $v
}

# ── Banner ────────────────────────────────────────────────────────────────────
Write-Host ""
Write-Host "============================================" -ForegroundColor Cyan
Write-Host "   ALZ-Hub Terraform Deployment" -ForegroundColor Cyan
Write-Host "============================================" -ForegroundColor Cyan

# ── STEP 1 — Deployment scope ─────────────────────────────────────────────────
Write-Host ""
Write-Host "STEP 1 — What do you want to deploy?" -ForegroundColor Yellow
Write-Host "  [1] Hub only           — hub networking only (Firewall, Bastion, Gateways)"
Write-Host "  [2] Identity only      — identity spoke only (hub already deployed)"
Write-Host "  [3] Hub + Identity     — full deployment: hub networking + identity spoke"
Write-Host ""

$scopeChoice = Read-ValidatedInput -Prompt "Enter 1, 2, or 3" -Valid @("1","2","3")

$DeployIdentity = $scopeChoice -in @("2","3")
$IdentityOnly   = $scopeChoice -eq "2"

# ── STEP 2 — Region mode ──────────────────────────────────────────────────────
Write-Host ""
if ($IdentityOnly) {
    Write-Host "STEP 2 — Region config (selects the matching identity overlay file)" -ForegroundColor Yellow
    Write-Host "  Choose the same region config that was used for your existing hub." -ForegroundColor DarkGray
    Write-Host "  Hub VNet and Firewall will be looked up from Azure — no hub changes will be made." -ForegroundColor DarkGray
} else {
    Write-Host "STEP 2 — Region configuration" -ForegroundColor Yellow
}
Write-Host "  [1] Single-Region  (examples\single-region.tfvars)"
Write-Host "  [2] Multi-Region   (examples\multi-region.tfvars)"
Write-Host ""

$regionChoice = Read-ValidatedInput -Prompt "Enter 1 or 2" -Valid @("1","2")

switch ($regionChoice) {
    "1" {
        $BaseVarFile         = Join-Path $ScriptRoot "examples\single-region.tfvars"
        $IdentityOverlayFile = Join-Path $ScriptRoot "examples\identity\single-region.tfvars"
        $ModeLabel           = "Single-Region"
    }
    "2" {
        $BaseVarFile         = Join-Path $ScriptRoot "examples\multi-region.tfvars"
        $IdentityOverlayFile = Join-Path $ScriptRoot "examples\identity\multi-region.tfvars"
        $ModeLabel           = "Multi-Region"
    }
}

if (-not (Test-Path $BaseVarFile)) {
    Write-Error "tfvars file not found: $BaseVarFile"
    exit 1
}

# ── STEP 3 — Identity subscription ID (only when identity is in scope) ────────
$IdentitySubId = $null
$ExtraVars     = @()

if ($DeployIdentity) {
    if (-not (Test-Path $IdentityOverlayFile)) {
        Write-Error "Identity overlay not found: $IdentityOverlayFile"
        exit 1
    }

    Write-Host ""
    Write-Host "STEP 3 — Identity subscription ID" -ForegroundColor Yellow
    Write-Host "  Enter the Azure subscription ID for the identity spoke."
    Write-Host "  (Leave blank to use the same subscription as the hub)"
    Write-Host ""

    $IdentitySubId = (Read-Host "Identity subscription ID").Trim()

    if ($IdentitySubId -ne "") {
        $guidPattern = '^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$'
        if ($IdentitySubId -notmatch $guidPattern) {
            Write-Error "Invalid subscription ID format. Expected a GUID (xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx)."
            exit 1
        }
        $ExtraVars += "-var=identity_subscription_id=$IdentitySubId"
    }
}

# ── Summary ───────────────────────────────────────────────────────────────────
$ScopeLabel = switch ($scopeChoice) {
    "1" { "Hub only" }
    "2" { "Identity only" }
    "3" { "Hub + Identity" }
}

Write-Host ""
Write-Host "Summary" -ForegroundColor Cyan
Write-Host "  Mode             : $ModeLabel"
Write-Host "  Scope            : $ScopeLabel"
Write-Host "  Base var-file    : $BaseVarFile"
if ($DeployIdentity) {
    Write-Host "  Identity overlay : $IdentityOverlayFile"
    if ($IdentitySubId -ne "") {
        Write-Host "  Identity sub ID  : $IdentitySubId  (overrides overlay file)"
    } else {
        Write-Host "  Identity sub ID  : (from overlay file)"
    }
    if ($IdentityOnly) {
        Write-Host "  Hub lookup       : via Azure data sources (hub resources untouched)"
    }
} else {
    Write-Host "  Identity spoke   : skipped  (identity_vnets = {})"
}
Write-Host "  Action           : $Action"
Write-Host ""

# ── terraform init ────────────────────────────────────────────────────────────
Write-Host ">>> terraform init" -ForegroundColor Cyan
Push-Location $ScriptRoot
try {
    terraform init
    if ($LASTEXITCODE -ne 0) { throw "terraform init failed (exit $LASTEXITCODE)" }

    # ── Build argument list ───────────────────────────────────────────────────
    $tfArgs = @($Action, "-var-file=$BaseVarFile")

    if ($DeployIdentity) {
        $tfArgs += "-var-file=$IdentityOverlayFile"
    } else {
        $tfArgs += '-var=identity_vnets={}'
    }

    $tfArgs += $ExtraVars

    if ($AutoApprove -and $Action -in @("apply", "destroy")) {
        $tfArgs += "-auto-approve"
    }

    Write-Host ""
    Write-Host ">>> terraform $tfArgs" -ForegroundColor Cyan
    terraform @tfArgs

    if ($LASTEXITCODE -ne 0) { throw "terraform $Action failed (exit $LASTEXITCODE)" }

    Write-Host ""
    Write-Host "Done." -ForegroundColor Green
}
finally {
    Pop-Location
}
