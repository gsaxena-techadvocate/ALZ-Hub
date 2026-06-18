# ============================================================
# Single-Region Hub — East US
# Azure Firewall Premium + Bastion Standard
# ============================================================

prefix                       = "hub"
connectivity_subscription_id = "aa99492d-2efe-4d6e-995c-ec734bd0cbb3" # <-- replace
identity_subscription_id     = "aa99492d-2efe-4d6e-995c-ec734bd0cbb3" # <-- replace (same or separate subscription)
root_management_group_id     = "root"

# ---- Azure Firewall ----
deploy_azure_firewall      = true
firewall_sku_tier          = "Premium"
firewall_threat_intel_mode = "Deny"

# ---- Gateways (set true to deploy) ----
deploy_vpn_gateway = false
deploy_er_gateway  = false
vpn_gateway_sku    = "VpnGw1AZ"
er_gateway_sku     = "ErGw1AZ"

# ---- Bastion ----
deploy_bastion = true
bastion_sku    = "Standard"

# ---- Availability Zones ----
# Set to [] for regions without zone support
availability_zones = ["1", "2", "3"]

# ---- Single Region ----
regions = [
  {
    name                     = "australiaeast"
    short_name               = "aus"
    hub_address_space        = ["10.0.0.0/16"]
    firewall_subnet_prefix   = "10.0.0.0/26" # /26 min for AzureFirewallSubnet
    gateway_subnet_prefix    = "10.0.1.0/27" # /27 min for GatewaySubnet
    bastion_subnet_prefix    = "10.0.2.0/26" # /26 min for AzureBastionSubnet
    management_subnet_prefix = "10.0.3.0/24"
  }
]

tags = {
  Environment  = "Production"
  ManagedBy    = "Terraform"
  Architecture = "ALZ-Hub-SingleRegion"
  CostCenter   = "Platform"
}
