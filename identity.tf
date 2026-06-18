# ============================================================
# Hub VNet data sources — looked up directly from Azure so that
# the identity spoke can be deployed independently of the hub
# module (i.e. identity-only deployments work without touching
# hub resources at all).
# ============================================================

data "azurerm_virtual_network" "hub" {
  for_each            = var.identity_vnets
  name                = "vnet-hub-${each.key}"
  resource_group_name = "rg-hub-${each.key}"
}

data "azurerm_firewall" "hub" {
  for_each            = var.deploy_azure_firewall ? var.identity_vnets : {}
  name                = "afw-hub-${each.key}"
  resource_group_name = "rg-hub-${each.key}"
}

# ============================================================
# Identity Spoke — one per region entry in var.identity_vnets
#
# Keys must match short_name values in var.regions.
# Leave identity_vnets = {} to skip identity spoke deployment.
# ============================================================

module "identity_spoke" {
  for_each = var.identity_vnets
  source   = "./modules/spokes/identity"

  providers = {
    azurerm.identity = azurerm.identity
    azurerm.hub      = azurerm
  }

  prefix                  = var.prefix
  location                = data.azurerm_virtual_network.hub[each.key].location
  short_name              = each.key
  address_space           = each.value.address_space
  dc_subnet_prefix        = each.value.dc_subnet_prefix
  hub_vnet_id             = data.azurerm_virtual_network.hub[each.key].id
  hub_vnet_name           = data.azurerm_virtual_network.hub[each.key].name
  hub_resource_group_name = data.azurerm_virtual_network.hub[each.key].resource_group_name
  hub_address_space       = data.azurerm_virtual_network.hub[each.key].address_space[0]
  firewall_private_ip     = var.deploy_azure_firewall ? data.azurerm_firewall.hub[each.key].ip_configuration[0].private_ip_address : null

  tags = var.tags
}
