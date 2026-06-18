# ============================================================
# Multi-Region Hub — East US (primary) + West US 2 (secondary)
# Azure Firewall Premium in each region + hub-to-hub VNet peering
# ============================================================

prefix                       = "contoso"
connectivity_subscription_id = "00000000-0000-0000-0000-000000000000" # <-- replace
identity_subscription_id     = "00000000-0000-0000-0000-000000000001" # <-- replace (same or separate subscription)
root_management_group_id     = "root"

# ---- Azure Firewall ----
deploy_azure_firewall      = true
firewall_sku_tier          = "Premium"
firewall_threat_intel_mode = "Deny"

# ---- Gateways ----
deploy_vpn_gateway = false
deploy_er_gateway  = false
vpn_gateway_sku    = "VpnGw1AZ"
er_gateway_sku     = "ErGw1AZ"

# ---- Bastion ----
deploy_bastion = true
bastion_sku    = "Standard"

# ---- Availability Zones ----
availability_zones = ["1", "2", "3"]

# ---- Two Regions (non-overlapping address spaces) ----
# Terraform creates full-mesh hub-to-hub VNet peering automatically.
regions = [
  {
    # Primary region — East US
    name                     = "eastus"
    short_name               = "eus"
    hub_address_space        = ["10.0.0.0/16"]
    firewall_subnet_prefix   = "10.0.0.0/26"
    gateway_subnet_prefix    = "10.0.1.0/27"
    bastion_subnet_prefix    = "10.0.2.0/26"
    management_subnet_prefix = "10.0.3.0/24"
  },
  {
    # Secondary region — West US 2
    name                     = "westus2"
    short_name               = "wus2"
    hub_address_space        = ["10.1.0.0/16"]
    firewall_subnet_prefix   = "10.1.0.0/26"
    gateway_subnet_prefix    = "10.1.1.0/27"
    bastion_subnet_prefix    = "10.1.2.0/26"
    management_subnet_prefix = "10.1.3.0/24"
  }
]

tags = {
  Environment  = "Production"
  ManagedBy    = "Terraform"
  Architecture = "ALZ-Hub-MultiRegion"
  CostCenter   = "Platform"
}
