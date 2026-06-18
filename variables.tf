# ============================================================
# Global Variables
# ============================================================

variable "prefix" {
  description = "Short prefix used in all resource and management group names (2-10 chars)."
  type        = string
  default     = "alz"

  validation {
    condition     = length(var.prefix) >= 2 && length(var.prefix) <= 10
    error_message = "prefix must be between 2 and 10 characters."
  }
}

variable "connectivity_subscription_id" {
  description = "Subscription ID for hub/connectivity resources (VNets, Firewall, Bastion, etc.)."
  type        = string
}

variable "identity_subscription_id" {
  description = "Subscription ID for identity resources (domain controllers, AD DS, etc.). Must be set even when identity_vnets = {} — use the same value as connectivity_subscription_id if a separate identity subscription is not available."
  type        = string
}

variable "root_management_group_id" {
  description = <<-EOT
    Name/ID of the management group that will be the direct parent of the Platform MG.
    Set to "root" to use the Tenant Root Group (recommended).
    Otherwise provide the management group name or GUID.
  EOT
  type        = string
  default     = "root"
}

variable "tags" {
  description = "Tags applied to every resource created by this root module."
  type        = map(string)
  default = {
    Environment  = "Production"
    ManagedBy    = "Terraform"
    Architecture = "ALZ-Hub"
  }
}

# ============================================================
# Region Variables
# ============================================================

variable "regions" {
  description = <<-EOT
    One entry = single-region hub.  Two or more entries = multi-region hub with hub-to-hub VNet peering.
    The first entry is treated as the primary region.

    Fields:
      name                     - Azure region slug  (e.g. "eastus")
      short_name               - 3-5 char abbreviation for naming  (e.g. "eus")
      hub_address_space        - Hub VNet CIDR(s)  (e.g. ["10.0.0.0/16"])
      firewall_subnet_prefix   - /26 or larger for AzureFirewallSubnet
      gateway_subnet_prefix    - /27 or larger for GatewaySubnet
      bastion_subnet_prefix    - /26 or larger for AzureBastionSubnet
      management_subnet_prefix - Any prefix for the management subnet
  EOT
  type = list(object({
    name                     = string
    short_name               = string
    hub_address_space        = list(string)
    firewall_subnet_prefix   = string
    gateway_subnet_prefix    = string
    bastion_subnet_prefix    = string
    management_subnet_prefix = string
  }))

  default = [
    {
      name                     = "eastus"
      short_name               = "eus"
      hub_address_space        = ["10.0.0.0/16"]
      firewall_subnet_prefix   = "10.0.0.0/26"
      gateway_subnet_prefix    = "10.0.1.0/27"
      bastion_subnet_prefix    = "10.0.2.0/26"
      management_subnet_prefix = "10.0.3.0/24"
    }
  ]
}

variable "availability_zones" {
  description = "Availability zones for zone-redundant resources (Firewall PIPs, Bastion PIPs). Set to [] for regions without zone support."
  type        = list(string)
  default     = ["1", "2", "3"]
}

# ============================================================
# Azure Firewall Variables
# ============================================================

variable "deploy_azure_firewall" {
  description = "Deploy Azure Firewall in each hub VNet."
  type        = bool
  default     = true
}

variable "firewall_sku_tier" {
  description = "Azure Firewall SKU tier. Premium is recommended for production (IDPS, TLS inspection)."
  type        = string
  default     = "Premium"

  validation {
    condition     = contains(["Standard", "Premium"], var.firewall_sku_tier)
    error_message = "firewall_sku_tier must be 'Standard' or 'Premium'."
  }
}

variable "firewall_threat_intel_mode" {
  description = "Threat Intelligence mode for Azure Firewall Policy."
  type        = string
  default     = "Deny"

  validation {
    condition     = contains(["Alert", "Deny", "Off"], var.firewall_threat_intel_mode)
    error_message = "firewall_threat_intel_mode must be Alert, Deny, or Off."
  }
}

# ============================================================
# Gateway Variables
# ============================================================

variable "deploy_vpn_gateway" {
  description = "Deploy a VPN Gateway in each hub VNet. Reserves GatewaySubnet."
  type        = bool
  default     = false
}

variable "deploy_er_gateway" {
  description = "Deploy an ExpressRoute Gateway in each hub VNet. Reserves GatewaySubnet."
  type        = bool
  default     = false
}

variable "vpn_gateway_sku" {
  description = "SKU for the VPN Gateway (used when deploy_vpn_gateway = true)."
  type        = string
  default     = "VpnGw1AZ"
}

variable "er_gateway_sku" {
  description = "SKU for the ExpressRoute Gateway (used when deploy_er_gateway = true)."
  type        = string
  default     = "ErGw1AZ"
}

# ============================================================
# Bastion Variables
# ============================================================

variable "deploy_bastion" {
  description = "Deploy Azure Bastion in each hub VNet."
  type        = bool
  default     = true
}

variable "bastion_sku" {
  description = "Azure Bastion SKU. Standard enables additional features (host scaling, IP-based connection)."
  type        = string
  default     = "Standard"

  validation {
    condition     = contains(["Basic", "Standard"], var.bastion_sku)
    error_message = "bastion_sku must be 'Basic' or 'Standard'."
  }
}

# ============================================================
# Identity Spoke Variables
# ============================================================

variable "identity_vnets" {
  description = <<-EOT
    Per-region identity spoke VNet configuration.
    Keys must match short_name values in var.regions.
    Set to {} (default) to skip identity spoke deployment entirely.

    Fields:
      address_space    - Identity VNet CIDR(s) — must not overlap hub or other spokes
      dc_subnet_prefix - CIDR for the domain controller subnet
  EOT
  type = map(object({
    address_space    = list(string)
    dc_subnet_prefix = string
  }))
  default = {}
}
