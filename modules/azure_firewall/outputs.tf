output "firewall_id" {
  description = "Azure Firewall resource ID."
  value       = azurerm_firewall.hub.id
}

output "firewall_name" {
  description = "Azure Firewall name."
  value       = azurerm_firewall.hub.name
}

output "firewall_private_ip" {
  description = "Private IP address of the Azure Firewall (used as UDR next-hop)."
  value       = azurerm_firewall.hub.ip_configuration[0].private_ip_address
}

output "firewall_public_ip" {
  description = "Public IP address of the Azure Firewall."
  value       = azurerm_public_ip.firewall.ip_address
}

output "firewall_policy_id" {
  description = "Firewall Policy resource ID."
  value       = azurerm_firewall_policy.hub.id
}

output "firewall_policy_name" {
  description = "Firewall Policy name."
  value       = azurerm_firewall_policy.hub.name
}
