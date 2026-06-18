# ============================================================
# Hub Network — one instance per region
# ============================================================

module "hub_network" {
  for_each = local.regions_map
  source   = "./modules/hub_network"

  prefix                   = var.prefix
  location                 = each.value.name
  short_name               = each.value.short_name
  address_space            = each.value.hub_address_space
  firewall_subnet_prefix   = each.value.firewall_subnet_prefix
  gateway_subnet_prefix    = each.value.gateway_subnet_prefix
  bastion_subnet_prefix    = each.value.bastion_subnet_prefix
  management_subnet_prefix = each.value.management_subnet_prefix

  deploy_firewall_subnet = var.deploy_azure_firewall
  deploy_gateway_subnet  = local.deploy_gateway_subnet
  deploy_bastion         = var.deploy_bastion
  bastion_sku            = var.bastion_sku
  availability_zones     = var.availability_zones

  tags = var.tags
}

# ============================================================
# Azure Firewall — one instance per region (when enabled)
# ============================================================

module "azure_firewall" {
  for_each   = var.deploy_azure_firewall ? local.regions_map : {}
  source     = "./modules/azure_firewall"
  depends_on = [module.hub_network]

  prefix              = var.prefix
  location            = each.value.name
  short_name          = each.value.short_name
  resource_group_name = module.hub_network[each.key].resource_group_name
  firewall_subnet_id  = module.hub_network[each.key].firewall_subnet_id

  sku_tier           = var.firewall_sku_tier
  threat_intel_mode  = var.firewall_threat_intel_mode
  availability_zones = var.availability_zones

  tags = var.tags
}

# ============================================================
# VPN Gateway — one instance per region (when enabled)
# ============================================================

resource "azurerm_public_ip" "vpn_gateway" {
  for_each = var.deploy_vpn_gateway ? local.regions_map : {}

  name                 = "pip-vpngw-hub-${each.value.short_name}"
  location             = each.value.name
  resource_group_name  = module.hub_network[each.key].resource_group_name
  allocation_method    = "Static"
  sku                  = "Standard"
  zones                = var.availability_zones
  ddos_protection_mode = "Disabled"
  tags                 = var.tags
}

resource "azurerm_virtual_network_gateway" "vpn" {
  for_each = var.deploy_vpn_gateway ? local.regions_map : {}

  name                = "vpngw-hub-${each.value.short_name}"
  location            = each.value.name
  resource_group_name = module.hub_network[each.key].resource_group_name
  type          = "Vpn"
  vpn_type      = "RouteBased"
  sku           = var.vpn_gateway_sku
  active_active = false
  bgp_enabled   = true

  ip_configuration {
    name                          = "ipconfig-vpngw"
    public_ip_address_id          = azurerm_public_ip.vpn_gateway[each.key].id
    private_ip_address_allocation = "Dynamic"
    subnet_id                     = module.hub_network[each.key].gateway_subnet_id
  }

  tags       = var.tags
  depends_on = [module.hub_network]
}

# ============================================================
# ExpressRoute Gateway — one instance per region (when enabled)
# ============================================================

resource "azurerm_public_ip" "er_gateway" {
  for_each = var.deploy_er_gateway ? local.regions_map : {}

  name                 = "pip-ergw-hub-${each.value.short_name}"
  location             = each.value.name
  resource_group_name  = module.hub_network[each.key].resource_group_name
  allocation_method    = "Static"
  sku                  = "Standard"
  zones                = var.availability_zones
  ddos_protection_mode = "Disabled"
  tags                 = var.tags
}

resource "azurerm_virtual_network_gateway" "er" {
  for_each = var.deploy_er_gateway ? local.regions_map : {}

  name                = "ergw-hub-${each.value.short_name}"
  location            = each.value.name
  resource_group_name = module.hub_network[each.key].resource_group_name
  type                = "ExpressRoute"
  sku                 = var.er_gateway_sku

  ip_configuration {
    name                          = "ipconfig-ergw"
    public_ip_address_id          = azurerm_public_ip.er_gateway[each.key].id
    private_ip_address_allocation = "Dynamic"
    subnet_id                     = module.hub_network[each.key].gateway_subnet_id
  }

  tags       = var.tags
  depends_on = [module.hub_network]
}

# ============================================================
# Default route (0.0.0.0/0) → Azure Firewall private IP
# Added to the hub route table when firewall is deployed
# ============================================================

resource "azurerm_route" "default_to_firewall" {
  for_each = var.deploy_azure_firewall ? local.regions_map : {}

  name                   = "route-default-to-afw"
  resource_group_name    = module.hub_network[each.key].resource_group_name
  route_table_name       = module.hub_network[each.key].route_table_name
  address_prefix         = "0.0.0.0/0"
  next_hop_type          = "VirtualAppliance"
  next_hop_in_ip_address = module.azure_firewall[each.key].firewall_private_ip

  depends_on = [module.hub_network, module.azure_firewall]
}

# ============================================================
# Associate hub route table with the Management subnet
# ============================================================

resource "azurerm_subnet_route_table_association" "management" {
  for_each = var.deploy_azure_firewall ? local.regions_map : {}

  subnet_id      = module.hub_network[each.key].management_subnet_id
  route_table_id = module.hub_network[each.key].route_table_id

  depends_on = [module.hub_network, azurerm_route.default_to_firewall]
}

# ============================================================
# Hub-to-Hub VNet Peering (full mesh, multi-region only)
# ============================================================

resource "azurerm_virtual_network_peering" "hub_to_hub" {
  for_each = local.vnet_peering_pairs

  name                      = "peer-${each.value.src_key}-to-${each.value.dst_key}"
  resource_group_name       = module.hub_network[each.value.src_key].resource_group_name
  virtual_network_name      = module.hub_network[each.value.src_key].vnet_name
  remote_virtual_network_id = module.hub_network[each.value.dst_key].vnet_id

  allow_virtual_network_access = true
  allow_forwarded_traffic      = true
  allow_gateway_transit        = false
  use_remote_gateways          = false

  depends_on = [module.hub_network]
}
