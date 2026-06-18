output "resource_group_name" {
  description = "Hub resource group name."
  value       = azurerm_resource_group.hub.name
}

output "resource_group_id" {
  description = "Hub resource group ID."
  value       = azurerm_resource_group.hub.id
}

output "vnet_id" {
  description = "Hub VNet resource ID."
  value       = azurerm_virtual_network.hub.id
}

output "vnet_name" {
  description = "Hub VNet name."
  value       = azurerm_virtual_network.hub.name
}

output "firewall_subnet_id" {
  description = "AzureFirewallSubnet ID (null when not created)."
  value       = var.deploy_firewall_subnet ? azurerm_subnet.firewall[0].id : null
}

output "gateway_subnet_id" {
  description = "GatewaySubnet ID (null when not created)."
  value       = var.deploy_gateway_subnet ? azurerm_subnet.gateway[0].id : null
}

output "bastion_subnet_id" {
  description = "AzureBastionSubnet ID (null when not created)."
  value       = var.deploy_bastion ? azurerm_subnet.bastion[0].id : null
}

output "management_subnet_id" {
  description = "Management subnet ID."
  value       = azurerm_subnet.management.id
}

output "route_table_id" {
  description = "Hub route table resource ID."
  value       = azurerm_route_table.hub.id
}

output "route_table_name" {
  description = "Hub route table name."
  value       = azurerm_route_table.hub.name
}

output "bastion_public_ip" {
  description = "Bastion public IP address (null when Bastion not deployed)."
  value       = var.deploy_bastion ? azurerm_public_ip.bastion[0].ip_address : null
}
