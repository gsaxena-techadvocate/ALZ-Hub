# ALZ-Hub — Azure Landing Zone Hub Networking

A production-ready Terraform module that deploys an enterprise-grade **Hub & Spoke** network topology following [Azure Landing Zone (ALZ)](https://learn.microsoft.com/en-us/azure/cloud-adoption-framework/ready/landing-zone/) design principles. Supports single-region and multi-region deployments with an interactive PowerShell deployment script.

---

## Table of Contents

- [Architecture Overview](#architecture-overview)
- [Features](#features)
- [Prerequisites](#prerequisites)
- [Repository Structure](#repository-structure)
- [Quick Start](#quick-start)
  - [1. Clone the Repository](#1-clone-the-repository)
  - [2. Configure Your Variables](#2-configure-your-variables)
  - [3. Deploy with the Interactive Script](#3-deploy-with-the-interactive-script)
  - [4. Deploy with Terraform Directly](#4-deploy-with-terraform-directly)
- [Deployment Scenarios](#deployment-scenarios)
  - [Hub Only](#hub-only)
  - [Hub + Identity](#hub--identity)
  - [Identity Only (Post-Hub)](#identity-only-post-hub)
- [Variable Reference](#variable-reference)
  - [Global Variables](#global-variables)
  - [Region Variables](#region-variables)
  - [Azure Firewall Variables](#azure-firewall-variables)
  - [Gateway Variables](#gateway-variables)
  - [Bastion Variables](#bastion-variables)
  - [Identity Spoke Variables](#identity-spoke-variables)
- [Examples](#examples)
  - [Single-Region (Australia East)](#single-region-australia-east)
  - [Multi-Region (East US + West US 2)](#multi-region-east-us--west-us-2)
- [Module Reference](#module-reference)
  - [hub\_network](#hub_network-module)
  - [azure\_firewall](#azure_firewall-module)
  - [spokes/identity](#spokesidentity-module)
- [Outputs](#outputs)
- [Management Group Hierarchy](#management-group-hierarchy)
- [Remote State Configuration](#remote-state-configuration)
- [Security Notes](#security-notes)
- [Contributing](#contributing)

---

## Architecture Overview

```
Tenant Root Group
└── <prefix>-platform (Management Group)
    ├── <prefix>-connectivity  ──► Connectivity Subscription
    │       Hub VNet (per region)
    │         ├── AzureFirewallSubnet   → Azure Firewall (Premium/Standard)
    │         ├── GatewaySubnet         → VPN / ExpressRoute Gateway (optional)
    │         ├── AzureBastionSubnet    → Azure Bastion (Basic/Standard)
    │         └── snet-management-*    → Jump-box / management hosts
    │
    ├── <prefix>-identity      ──► Identity Subscription
    │       Identity Spoke VNet (per region)
    │         └── snet-dc-*            → Domain Controllers (AD DS)
    │
    └── <prefix>-management    ──► (Management Subscription — manual association)
```

In **multi-region** mode, Terraform automatically creates full-mesh hub-to-hub VNet peering between all hub VNets.

---

## Features

| Feature | Details |
|---|---|
| **Hub VNet** | Per-region hub VNet with dedicated subnets for Firewall, Gateway, Bastion, and Management |
| **Azure Firewall** | Standard or Premium SKU; Firewall Policy with DNS proxy, base network + application rules, Threat Intelligence in Deny mode |
| **Azure Bastion** | Basic or Standard SKU; zone-redundant Public IP |
| **VPN Gateway** | Optional; zone-aware SKU (e.g. `VpnGw1AZ`); BGP enabled |
| **ExpressRoute Gateway** | Optional; zone-aware SKU (e.g. `ErGw1AZ`) |
| **Hub-to-Hub Peering** | Automatic full-mesh VNet peering in multi-region mode |
| **Management Groups** | Platform, Connectivity, Identity, Management MGs with subscription associations |
| **Identity Spoke** | Optional; dedicated VNet + Domain Controller subnet + NSG; VNet-peered to hub |
| **Multi-Region** | Deploy identical hubs in 2+ Azure regions — address spaces must not overlap |
| **Interactive Deployer** | `deploy.ps1` guides you through scope, region, and subscription selection |

---

## Prerequisites

| Requirement | Minimum Version |
|---|---|
| [Terraform](https://developer.hashicorp.com/terraform/downloads) | `>= 1.5.0` |
| [AzureRM Provider](https://registry.terraform.io/providers/hashicorp/azurerm/latest) | `~> 4.0` |
| [Azure CLI](https://learn.microsoft.com/en-us/cli/azure/install-azure-cli) | Latest |
| [PowerShell](https://learn.microsoft.com/en-us/powershell/scripting/install/installing-powershell) | `>= 5.1` (for `deploy.ps1`) |

### Azure Permissions

The identity running Terraform must have the following permissions:

- **Connectivity Subscription**: `Owner` or `Contributor` + `User Access Administrator`
- **Identity Subscription**: `Owner` or `Contributor` (when deploying identity spoke)
- **Tenant Root / Parent Management Group**: `Management Group Contributor` (to create management groups)

### Azure CLI Authentication

```powershell
az login
az account set --subscription "<connectivity-subscription-id>"
```

---

## Repository Structure

```
ALZ-Hub/
├── deploy.ps1                        # Interactive PowerShell deployment wrapper
├── providers.tf                      # Terraform & AzureRM provider configuration
├── variables.tf                      # All input variable definitions
├── locals.tf                         # Computed locals (region map, peering pairs)
├── management_groups.tf              # ALZ management group hierarchy
├── hub_networking.tf                 # Hub VNet, Firewall, Gateway, Bastion, peering
├── identity.tf                       # Identity spoke module invocation
├── outputs.tf                        # Root module outputs
│
├── examples/
│   ├── single-region.tfvars          # Hub — single region (Australia East)
│   ├── multi-region.tfvars           # Hub — two regions (East US + West US 2)
│   └── identity/
│       ├── single-region.tfvars      # Identity overlay — single region
│       └── multi-region.tfvars       # Identity overlay — two regions
│
└── modules/
    ├── hub_network/                  # Hub VNet, subnets, NSG, Bastion, route table
    │   ├── main.tf
    │   ├── variables.tf
    │   └── outputs.tf
    ├── azure_firewall/               # Azure Firewall + Policy + base rule collections
    │   ├── main.tf
    │   ├── variables.tf
    │   └── outputs.tf
    └── spokes/
        └── identity/                 # Identity spoke VNet + DC subnet + NSG + peering
            ├── main.tf
            ├── variables.tf
            └── outputs.tf
```

---

## Quick Start

### 1. Clone the Repository

```bash
git clone https://github.com/<your-org>/ALZ-Hub.git
cd ALZ-Hub
```

### 2. Configure Your Variables

Copy the appropriate example file and update the subscription IDs and region settings:

```bash
# For single-region deployment
copy examples\single-region.tfvars my.tfvars
```

Edit `my.tfvars` — at minimum replace these placeholder values:

```hcl
prefix                       = "contoso"          # 2–10 character prefix
connectivity_subscription_id = "<your-sub-id>"    # Connectivity subscription GUID
identity_subscription_id     = "<your-sub-id>"    # Identity subscription GUID (or same as above)
root_management_group_id     = "root"             # "root" = Tenant Root Group
```

### 3. Deploy with the Interactive Script

`deploy.ps1` is the recommended way to run deployments. It prompts you through all choices:

```powershell
# Dry-run (plan only — default)
.\deploy.ps1

# Apply changes
.\deploy.ps1 -Action apply

# Apply without confirmation prompt
.\deploy.ps1 -Action apply -AutoApprove

# Destroy (use with caution)
.\deploy.ps1 -Action destroy
```

The script will ask:

1. **Deployment scope** — Hub only | Identity only | Hub + Identity
2. **Region configuration** — Single-Region or Multi-Region
3. **Identity subscription ID** — prompted when identity is in scope

### 4. Deploy with Terraform Directly

```powershell
# Initialise providers and modules
terraform init

# Plan — single-region hub only
terraform plan -var-file="examples/single-region.tfvars"

# Apply — single-region hub only
terraform apply -var-file="examples/single-region.tfvars"

# Plan — single-region hub + identity spoke
terraform plan `
  -var-file="examples/single-region.tfvars" `
  -var-file="examples/identity/single-region.tfvars"

# Apply — multi-region hub + identity spokes
terraform apply `
  -var-file="examples/multi-region.tfvars" `
  -var-file="examples/identity/multi-region.tfvars"
```

---

## Deployment Scenarios

### Hub Only

Deploys hub VNet(s), Azure Firewall, Bastion, optional Gateways, and management groups. Identity spoke is **not** created (`identity_vnets = {}`).

```powershell
.\deploy.ps1 -Action apply
# Choose: [1] Hub only → [1] Single-Region or [2] Multi-Region
```

### Hub + Identity

Deploys hub networking **and** the identity spoke in one operation.

```powershell
.\deploy.ps1 -Action apply
# Choose: [3] Hub + Identity → region → enter identity subscription ID
```

### Identity Only (Post-Hub)

Adds the identity spoke to an already-deployed hub. Hub resources are **read from Azure** via data sources — no hub changes are made.

```powershell
.\deploy.ps1 -Action apply
# Choose: [2] Identity only → region (must match hub) → enter identity subscription ID
```

---

## Variable Reference

### Global Variables

| Variable | Type | Default | Description |
|---|---|---|---|
| `prefix` | `string` | `"alz"` | 2–10 character prefix used in all resource and management group names |
| `connectivity_subscription_id` | `string` | — | **Required.** Subscription ID for hub/connectivity resources |
| `identity_subscription_id` | `string` | — | **Required.** Subscription ID for identity resources. May be the same as the connectivity subscription |
| `root_management_group_id` | `string` | `"root"` | Parent management group. `"root"` uses the Tenant Root Group |
| `tags` | `map(string)` | See below | Tags applied to every resource |

Default tags:
```hcl
tags = {
  Environment  = "Production"
  ManagedBy    = "Terraform"
  Architecture = "ALZ-Hub"
}
```

### Region Variables

| Variable | Type | Default | Description |
|---|---|---|---|
| `regions` | `list(object)` | East US / 10.0.0.0/16 | One entry = single-region. Two or more = multi-region with hub-to-hub peering |
| `availability_zones` | `list(string)` | `["1","2","3"]` | Zones for zone-redundant resources. Set to `[]` for non-zone regions |

**Region object fields:**

| Field | Description | Minimum Size |
|---|---|---|
| `name` | Azure region slug (e.g. `"eastus"`) | — |
| `short_name` | 3–5 char abbreviation for naming (e.g. `"eus"`) | — |
| `hub_address_space` | Hub VNet CIDR(s) | — |
| `firewall_subnet_prefix` | `AzureFirewallSubnet` CIDR | `/26` |
| `gateway_subnet_prefix` | `GatewaySubnet` CIDR | `/27` |
| `bastion_subnet_prefix` | `AzureBastionSubnet` CIDR | `/26` |
| `management_subnet_prefix` | Management/jump-box subnet CIDR | Any |

### Azure Firewall Variables

| Variable | Type | Default | Description |
|---|---|---|---|
| `deploy_azure_firewall` | `bool` | `true` | Deploy Azure Firewall in each hub VNet |
| `firewall_sku_tier` | `string` | `"Premium"` | `"Standard"` or `"Premium"` (Premium recommended for production) |
| `firewall_threat_intel_mode` | `string` | `"Deny"` | Threat Intelligence mode: `"Alert"`, `"Deny"`, or `"Off"` |

### Gateway Variables

| Variable | Type | Default | Description |
|---|---|---|---|
| `deploy_vpn_gateway` | `bool` | `false` | Deploy a VPN Gateway in each hub VNet |
| `deploy_er_gateway` | `bool` | `false` | Deploy an ExpressRoute Gateway in each hub VNet |
| `vpn_gateway_sku` | `string` | `"VpnGw1AZ"` | VPN Gateway SKU (used when `deploy_vpn_gateway = true`) |
| `er_gateway_sku` | `string` | `"ErGw1AZ"` | ExpressRoute Gateway SKU (used when `deploy_er_gateway = true`) |

> **Note:** `GatewaySubnet` is reserved automatically when either gateway is enabled.

### Bastion Variables

| Variable | Type | Default | Description |
|---|---|---|---|
| `deploy_bastion` | `bool` | `true` | Deploy Azure Bastion in each hub VNet |
| `bastion_sku` | `string` | `"Standard"` | `"Basic"` or `"Standard"` (Standard enables host scaling, IP-based connections) |

### Identity Spoke Variables

| Variable | Type | Default | Description |
|---|---|---|---|
| `identity_vnets` | `map(object)` | `{}` | Per-region identity spoke config. Keys must match `short_name` values in `var.regions`. Set to `{}` to skip |

**Identity VNet object fields:**

| Field | Description |
|---|---|
| `address_space` | Identity VNet CIDR(s) — must not overlap hub or other spokes |
| `dc_subnet_prefix` | CIDR for the domain controller subnet |

---

## Examples

### Single-Region (Australia East)

`examples/single-region.tfvars`

```hcl
prefix                       = "hub"
connectivity_subscription_id = "<your-connectivity-sub-id>"
identity_subscription_id     = "<your-connectivity-sub-id>"
root_management_group_id     = "root"

deploy_azure_firewall      = true
firewall_sku_tier          = "Premium"
firewall_threat_intel_mode = "Deny"

deploy_vpn_gateway = false
deploy_er_gateway  = false
deploy_bastion     = true
bastion_sku        = "Standard"

availability_zones = ["1", "2", "3"]

regions = [
  {
    name                     = "australiaeast"
    short_name               = "aus"
    hub_address_space        = ["10.0.0.0/16"]
    firewall_subnet_prefix   = "10.0.0.0/26"
    gateway_subnet_prefix    = "10.0.1.0/27"
    bastion_subnet_prefix    = "10.0.2.0/26"
    management_subnet_prefix = "10.0.3.0/24"
  }
]
```

To add an identity spoke, use the overlay file `examples/identity/single-region.tfvars`:

```hcl
identity_subscription_id = "<your-identity-sub-id>"

identity_vnets = {
  aus = {                            # key must match short_name
    address_space    = ["10.10.0.0/16"]
    dc_subnet_prefix = "10.10.0.0/24"
  }
}
```

### Multi-Region (East US + West US 2)

`examples/multi-region.tfvars`

```hcl
prefix                       = "contoso"
connectivity_subscription_id = "<your-connectivity-sub-id>"
identity_subscription_id     = "<your-identity-sub-id>"
root_management_group_id     = "root"

deploy_azure_firewall      = true
firewall_sku_tier          = "Premium"
deploy_bastion             = true
bastion_sku                = "Standard"
availability_zones         = ["1", "2", "3"]

regions = [
  {
    name                     = "eastus"
    short_name               = "eus"
    hub_address_space        = ["10.0.0.0/16"]
    firewall_subnet_prefix   = "10.0.0.0/26"
    gateway_subnet_prefix    = "10.0.1.0/27"
    bastion_subnet_prefix    = "10.0.2.0/26"
    management_subnet_prefix = "10.0.3.0/24"
  },
  {
    name                     = "westus2"
    short_name               = "wus2"
    hub_address_space        = ["10.1.0.0/16"]    # non-overlapping
    firewall_subnet_prefix   = "10.1.0.0/26"
    gateway_subnet_prefix    = "10.1.1.0/27"
    bastion_subnet_prefix    = "10.1.2.0/26"
    management_subnet_prefix = "10.1.3.0/24"
  }
]
```

Hub-to-hub VNet peering is created automatically when two or more regions are defined.

---

## Module Reference

### `hub_network` Module

**Path:** `modules/hub_network`

Creates the hub Virtual Network and all associated resources for a single region.

**Resources created:**
- Resource Group: `rg-hub-<short_name>`
- Virtual Network: `vnet-hub-<short_name>`
- Subnets: `AzureFirewallSubnet`, `GatewaySubnet` (optional), `AzureBastionSubnet` (optional), `snet-management-<short_name>`
- NSG for management subnet (allows SSH/RDP only from Bastion subnet)
- Route Table associated to management subnet
- Azure Bastion Host + zone-redundant Public IP (when `deploy_bastion = true`)

### `azure_firewall` Module

**Path:** `modules/azure_firewall`

Deploys Azure Firewall with a Firewall Policy and a base rule collection group.

**Resources created:**
- Public IP: `pip-afw-hub-<short_name>`
- Firewall Policy: `afwp-hub-<short_name>` (DNS proxy enabled)
- Azure Firewall: `afw-hub-<short_name>`
- Base Rule Collection Group (`priority 100`) including:
  - Allow DNS (UDP/TCP port 53)
  - Allow Azure infrastructure traffic
  - Allow NTP (UDP port 123)
  - Allow HTTP/HTTPS outbound

### `spokes/identity` Module

**Path:** `modules/spokes/identity`

Creates the identity spoke VNet in the identity subscription and peers it to the hub.

**Resources created (identity subscription):**
- Resource Group: `rg-identity-<short_name>`
- Virtual Network: `vnet-identity-<short_name>`
- Subnet: `snet-dc-<short_name>` (domain controllers)
- NSG with AD DS / DNS rules (Kerberos, LDAP, RPC, DNS, etc.)
- Route Table routing traffic through the hub Firewall private IP
- VNet Peering: identity → hub

**Resources created (connectivity subscription):**
- VNet Peering: hub → identity

---

## Outputs

| Output | Description |
|---|---|
| `platform_management_group_id` | Resource ID of the Platform management group |
| `connectivity_management_group_id` | Resource ID of the Connectivity management group |
| `identity_management_group_id` | Resource ID of the Identity management group |
| `management_management_group_id` | Resource ID of the Management management group |
| `hub_resource_group_names` | Map of `short_name → hub resource group name` |
| `hub_vnet_ids` | Map of `short_name → hub VNet resource ID` |
| `hub_vnet_names` | Map of `short_name → hub VNet name` |
| `hub_route_table_ids` | Map of `short_name → hub route table resource ID` |
| `hub_management_subnet_ids` | Map of `short_name → management subnet ID` |
| `bastion_public_ips` | Map of `short_name → Bastion public IP` (null when not deployed) |

---

## Management Group Hierarchy

This module creates the following management group structure under the specified `root_management_group_id`:

```
<root>
└── <prefix>-platform  ("ALZ - Platform")
    ├── <prefix>-connectivity  ("ALZ - Connectivity")  ← connectivity sub associated
    ├── <prefix>-identity      ("ALZ - Identity")
    └── <prefix>-management    ("ALZ - Management")
```

- The connectivity subscription is automatically associated with the `<prefix>-connectivity` management group.
- The identity subscription association must be done manually or via policy if using a separate subscription.

---

## Remote State Configuration

It is strongly recommended to store Terraform state in Azure Blob Storage for team use. Uncomment and configure the `backend` block in `providers.tf`:

```hcl
terraform {
  backend "azurerm" {
    resource_group_name  = "rg-tfstate"
    storage_account_name = "sttfstate<unique>"
    container_name       = "tfstate"
    key                  = "alz-hub.tfstate"
  }
}
```

Create the storage account before running `terraform init`:

```bash
az group create --name rg-tfstate --location eastus
az storage account create \
  --name sttfstate<unique> \
  --resource-group rg-tfstate \
  --sku Standard_LRS \
  --encryption-services blob

az storage container create \
  --name tfstate \
  --account-name sttfstate<unique>
```

Then re-initialise Terraform with the backend:

```powershell
terraform init -reconfigure
```

---

## Security Notes

- **State file**: `terraform.tfstate` and `terraform.tfstate.backup` are excluded from version control via `.gitignore`. **Never commit state files** — they may contain sensitive values.
- **Subscription IDs in `*.tfvars`**: Replace all placeholder GUIDs (`00000000-...`) before committing. Consider using environment variables or a secrets manager for subscription IDs.
- **Firewall Threat Intelligence**: Set to `Deny` by default — known malicious IPs and FQDNs are blocked automatically.
- **Management subnet NSG**: Inbound SSH (22) and RDP (3389) are allowed only from the `AzureBastionSubnet` CIDR, not from the internet.
- **Resource group deletion protection**: The AzureRM provider is configured with `prevent_deletion_if_contains_resources = true` to guard against accidental resource group deletion.

### Recommended `.gitignore`

```
# Terraform state
terraform.tfstate
terraform.tfstate.backup
.terraform/
*.tfplan

# Variable files with real subscription IDs
*.auto.tfvars

# Credential files
*.pem
*.key
```

---

## Contributing

1. Fork the repository and create a feature branch.
2. Run `terraform fmt` and `terraform validate` before submitting a pull request.
3. Update the relevant example `*.tfvars` files and this README if adding new variables.
4. Ensure subnet CIDRs in examples do not overlap.

---

## License

This project is licensed under the [MIT License](LICENSE).
