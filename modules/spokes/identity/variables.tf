variable "prefix" {
  description = "Short prefix for resource naming."
  type        = string
}

variable "location" {
  description = "Azure region to deploy into."
  type        = string
}

variable "short_name" {
  description = "Short region abbreviation used in resource names (e.g. eus, wus2)."
  type        = string
}

variable "address_space" {
  description = "Address space for the identity spoke VNet."
  type        = list(string)
}

variable "dc_subnet_prefix" {
  description = "CIDR prefix for the domain controller subnet."
  type        = string
}

variable "hub_vnet_id" {
  description = "Resource ID of the hub VNet to peer with."
  type        = string
}

variable "hub_vnet_name" {
  description = "Name of the hub VNet — used for the hub-side peering resource."
  type        = string
}

variable "hub_resource_group_name" {
  description = "Resource group of the hub VNet — used for the hub-side peering resource."
  type        = string
}

variable "hub_address_space" {
  description = "First CIDR of the hub VNet address space — used in NSG rules to allow management traffic from hub."
  type        = string
}

variable "firewall_private_ip" {
  description = "Azure Firewall private IP for the default UDR route. Set to null to omit the route (not recommended for production)."
  type        = string
  default     = null
}

variable "tags" {
  description = "Tags to apply to all resources."
  type        = map(string)
  default     = {}
}
