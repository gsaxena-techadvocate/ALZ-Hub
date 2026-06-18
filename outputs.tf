# ============================================================
# Management Group Outputs
# ============================================================

output "platform_management_group_id" {
  description = "Resource ID of the Platform management group."
  value       = azurerm_management_group.platform.id
}

output "connectivity_management_group_id" {
  description = "Resource ID of the Connectivity management group."
  value       = azurerm_management_group.connectivity.id
}

output "identity_management_group_id" {
  description = "Resource ID of the Identity management group."
  value       = azurerm_management_group.identity.id
}

output "management_management_group_id" {
  description = "Resource ID of the Management management group."
  value       = azurerm_management_group.management.id
}

# ============================================================
# Hub Network Outputs
# ============================================================

output "hub_resource_group_names" {
  description = "Map of region short_name → hub resource group name."
  value       = { for k, v in module.hub_network : k => v.resource_group_name }
}

output "hub_vnet_ids" {
  description = "Map of region short_name → hub VNet resource ID."
  value       = { for k, v in module.hub_network : k => v.vnet_id }
}

output "hub_vnet_names" {
  description = "Map of region short_name → hub VNet name."
  value       = { for k, v in module.hub_network : k => v.vnet_name }
}

output "hub_route_table_ids" {
  description = "Map of region short_name → hub route table resource ID."
  value       = { for k, v in module.hub_network : k => v.route_table_id }
}

output "hub_management_subnet_ids" {
  description = "Map of region short_name → management subnet ID."
  value       = { for k, v in module.hub_network : k => v.management_subnet_id }
}

output "bastion_public_ips" {
  description = "Map of region short_name → Bastion public IP address (null when Bastion not deployed)."
  value       = { for k, v in module.hub_network : k => v.bastion_public_ip }
}

# ============================================================
# Azure Firewall Outputs
# ============================================================

output "firewall_ids" {
  description = "Map of region short_name → Azure Firewall resource ID."
  value       = var.deploy_azure_firewall ? { for k, v in module.azure_firewall : k => v.firewall_id } : {}
}

output "firewall_private_ips" {
  description = "Map of region short_name → Azure Firewall private IP address."
  value       = var.deploy_azure_firewall ? { for k, v in module.azure_firewall : k => v.firewall_private_ip } : {}
}

output "firewall_public_ips" {
  description = "Map of region short_name → Azure Firewall public IP address."
  value       = var.deploy_azure_firewall ? { for k, v in module.azure_firewall : k => v.firewall_public_ip } : {}
}

output "firewall_policy_ids" {
  description = "Map of region short_name → Firewall Policy resource ID."
  value       = var.deploy_azure_firewall ? { for k, v in module.azure_firewall : k => v.firewall_policy_id } : {}
}

# ============================================================
# Gateway Outputs
# ============================================================

output "vpn_gateway_ids" {
  description = "Map of region short_name → VPN Gateway resource ID (empty when not deployed)."
  value       = var.deploy_vpn_gateway ? { for k, v in azurerm_virtual_network_gateway.vpn : k => v.id } : {}
}

output "er_gateway_ids" {
  description = "Map of region short_name → ExpressRoute Gateway resource ID (empty when not deployed)."
  value       = var.deploy_er_gateway ? { for k, v in azurerm_virtual_network_gateway.er : k => v.id } : {}
}

# ============================================================
# Identity Spoke Outputs
# ============================================================

output "identity_vnet_ids" {
  description = "Map of region short_name → identity spoke VNet resource ID (empty when identity_vnets = {})."
  value       = { for k, v in module.identity_spoke : k => v.vnet_id }
}

output "identity_resource_group_names" {
  description = "Map of region short_name → identity resource group name (empty when identity_vnets = {})."
  value       = { for k, v in module.identity_spoke : k => v.resource_group_name }
}

output "identity_dc_subnet_ids" {
  description = "Map of region short_name → domain controller subnet ID (empty when identity_vnets = {})."
  value       = { for k, v in module.identity_spoke : k => v.dc_subnet_id }
}
