output "resource_group_name" {
  description = "Identity resource group name."
  value       = azurerm_resource_group.identity.name
}

output "resource_group_id" {
  description = "Identity resource group resource ID."
  value       = azurerm_resource_group.identity.id
}

output "vnet_id" {
  description = "Identity spoke VNet resource ID."
  value       = azurerm_virtual_network.identity.id
}

output "vnet_name" {
  description = "Identity spoke VNet name."
  value       = azurerm_virtual_network.identity.name
}

output "dc_subnet_id" {
  description = "Domain controller subnet resource ID."
  value       = azurerm_subnet.domain_controllers.id
}

output "route_table_id" {
  description = "Identity spoke route table resource ID."
  value       = azurerm_route_table.identity.id
}
