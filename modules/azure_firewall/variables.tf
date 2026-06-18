variable "prefix" {
  description = "Short prefix for resource naming."
  type        = string
}

variable "location" {
  description = "Azure region to deploy into."
  type        = string
}

variable "short_name" {
  description = "Short region abbreviation used in resource names."
  type        = string
}

variable "resource_group_name" {
  description = "Resource group to deploy the firewall resources into."
  type        = string
}

variable "firewall_subnet_id" {
  description = "Resource ID of the AzureFirewallSubnet."
  type        = string
}

variable "sku_tier" {
  description = "Azure Firewall SKU tier (Standard or Premium)."
  type        = string
  default     = "Premium"
}

variable "threat_intel_mode" {
  description = "Firewall Threat Intelligence mode (Alert, Deny, or Off)."
  type        = string
  default     = "Deny"
}

variable "availability_zones" {
  description = "Availability zones for zone-redundant deployment."
  type        = list(string)
  default     = ["1", "2", "3"]
}

variable "dns_proxy_enabled" {
  description = "Enable DNS proxy on the firewall policy (required for FQDN network rules)."
  type        = bool
  default     = true
}

variable "tags" {
  description = "Tags to apply to all resources."
  type        = map(string)
  default     = {}
}
