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
  description = "Address space for the hub VNet."
  type        = list(string)
}

variable "firewall_subnet_prefix" {
  description = "CIDR prefix for AzureFirewallSubnet (/26 minimum)."
  type        = string
}

variable "gateway_subnet_prefix" {
  description = "CIDR prefix for GatewaySubnet (/27 minimum)."
  type        = string
}

variable "bastion_subnet_prefix" {
  description = "CIDR prefix for AzureBastionSubnet (/26 minimum)."
  type        = string
}

variable "management_subnet_prefix" {
  description = "CIDR prefix for the management subnet."
  type        = string
}

variable "deploy_firewall_subnet" {
  description = "Create AzureFirewallSubnet."
  type        = bool
  default     = true
}

variable "deploy_gateway_subnet" {
  description = "Create GatewaySubnet."
  type        = bool
  default     = false
}

variable "deploy_bastion" {
  description = "Deploy Azure Bastion host."
  type        = bool
  default     = true
}

variable "bastion_sku" {
  description = "Azure Bastion SKU (Basic or Standard)."
  type        = string
  default     = "Standard"
}

variable "availability_zones" {
  description = "Availability zones for zone-redundant public IPs."
  type        = list(string)
  default     = ["1", "2", "3"]
}

variable "tags" {
  description = "Tags to apply to all resources."
  type        = map(string)
  default     = {}
}
