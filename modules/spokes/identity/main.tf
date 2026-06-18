# ============================================================
# Provider alias declarations
# This module operates across two subscriptions:
#   azurerm.identity  — identity subscription (spoke resources)
#   azurerm.hub       — connectivity subscription (hub-side peering)
# ============================================================

terraform {
  required_providers {
    azurerm = {
      source                = "hashicorp/azurerm"
      configuration_aliases = [azurerm.identity, azurerm.hub]
    }
  }
}

# ============================================================
# Resource Group  (identity subscription)
# ============================================================

resource "azurerm_resource_group" "identity" {
  provider = azurerm.identity

  name     = "rg-identity-${var.short_name}"
  location = var.location
  tags     = var.tags
}

# ============================================================
# Identity Spoke VNet  (identity subscription)
# ============================================================

resource "azurerm_virtual_network" "identity" {
  provider = azurerm.identity

  name                = "vnet-identity-${var.short_name}"
  location            = azurerm_resource_group.identity.location
  resource_group_name = azurerm_resource_group.identity.name
  address_space       = var.address_space
  tags                = var.tags
}

# ============================================================
# Domain Controller Subnet
# ============================================================

resource "azurerm_subnet" "domain_controllers" {
  provider = azurerm.identity

  name                 = "snet-dc-${var.short_name}"
  resource_group_name  = azurerm_resource_group.identity.name
  virtual_network_name = azurerm_virtual_network.identity.name
  address_prefixes     = [var.dc_subnet_prefix]
}

# ============================================================
# NSG — Domain Controller Subnet
# Allows core AD/DNS traffic inbound from the virtual network.
# All other inbound traffic is explicitly denied.
# ============================================================

resource "azurerm_network_security_group" "domain_controllers" {
  provider = azurerm.identity

  name                = "nsg-dc-${var.short_name}"
  location            = azurerm_resource_group.identity.location
  resource_group_name = azurerm_resource_group.identity.name
  tags                = var.tags

  # DNS
  security_rule {
    name                       = "Allow-DNS-Inbound"
    priority                   = 100
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "*"
    source_port_range          = "*"
    destination_port_range     = "53"
    source_address_prefix      = "VirtualNetwork"
    destination_address_prefix = var.dc_subnet_prefix
  }

  # Kerberos
  security_rule {
    name                       = "Allow-Kerberos-Inbound"
    priority                   = 110
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "*"
    source_port_range          = "*"
    destination_port_range     = "88"
    source_address_prefix      = "VirtualNetwork"
    destination_address_prefix = var.dc_subnet_prefix
  }

  # LDAP (plain + SSL) + Global Catalog
  security_rule {
    name                       = "Allow-LDAP-Inbound"
    priority                   = 120
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "*"
    source_port_range          = "*"
    destination_port_ranges    = ["389", "636", "3268", "3269"]
    source_address_prefix      = "VirtualNetwork"
    destination_address_prefix = var.dc_subnet_prefix
  }

  # RPC endpoint mapper + dynamic RPC
  security_rule {
    name                       = "Allow-RPC-Inbound"
    priority                   = 130
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_ranges    = ["135", "49152-65535"]
    source_address_prefix      = "VirtualNetwork"
    destination_address_prefix = var.dc_subnet_prefix
  }

  # Kerberos password change + SMB (SYSVOL/NETLOGON replication)
  security_rule {
    name                       = "Allow-KerberosChange-SMB-Inbound"
    priority                   = 140
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "*"
    source_port_range          = "*"
    destination_port_ranges    = ["445", "464"]
    source_address_prefix      = "VirtualNetwork"
    destination_address_prefix = var.dc_subnet_prefix
  }

  # RDP from hub address space (Bastion traverses the hub)
  security_rule {
    name                       = "Allow-RDP-From-Hub"
    priority                   = 200
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "3389"
    source_address_prefix      = var.hub_address_space
    destination_address_prefix = var.dc_subnet_prefix
  }

  # Explicit deny-all — everything else is blocked
  security_rule {
    name                       = "Deny-All-Inbound"
    priority                   = 4096
    direction                  = "Inbound"
    access                     = "Deny"
    protocol                   = "*"
    source_port_range          = "*"
    destination_port_range     = "*"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }
}

resource "azurerm_subnet_network_security_group_association" "domain_controllers" {
  provider = azurerm.identity

  subnet_id                 = azurerm_subnet.domain_controllers.id
  network_security_group_id = azurerm_network_security_group.domain_controllers.id
}

# ============================================================
# Route Table — force-tunnel all traffic through Azure Firewall
# Only created when a firewall private IP is provided.
# ============================================================

resource "azurerm_route_table" "identity" {
  provider = azurerm.identity

  name                          = "rt-identity-${var.short_name}"
  location                      = azurerm_resource_group.identity.location
  resource_group_name           = azurerm_resource_group.identity.name
  bgp_route_propagation_enabled = false
  tags                          = var.tags
}

resource "azurerm_route" "default_to_firewall" {
  count    = var.firewall_private_ip != null ? 1 : 0
  provider = azurerm.identity

  name                   = "route-default-to-afw"
  resource_group_name    = azurerm_resource_group.identity.name
  route_table_name       = azurerm_route_table.identity.name
  address_prefix         = "0.0.0.0/0"
  next_hop_type          = "VirtualAppliance"
  next_hop_in_ip_address = var.firewall_private_ip
}

resource "azurerm_subnet_route_table_association" "domain_controllers" {
  provider = azurerm.identity

  subnet_id      = azurerm_subnet.domain_controllers.id
  route_table_id = azurerm_route_table.identity.id

  depends_on = [azurerm_route.default_to_firewall]
}

# ============================================================
# VNet Peering — Identity spoke → Hub
# Created in the identity subscription.
# ============================================================

resource "azurerm_virtual_network_peering" "identity_to_hub" {
  provider = azurerm.identity

  name                         = "peer-identity-${var.short_name}-to-hub"
  resource_group_name          = azurerm_resource_group.identity.name
  virtual_network_name         = azurerm_virtual_network.identity.name
  remote_virtual_network_id    = var.hub_vnet_id
  allow_virtual_network_access = true
  allow_forwarded_traffic      = true
  allow_gateway_transit        = false
  use_remote_gateways          = false
}

# ============================================================
# VNet Peering — Hub → Identity spoke
# Created in the connectivity (hub) subscription.
# ============================================================

resource "azurerm_virtual_network_peering" "hub_to_identity" {
  provider = azurerm.hub

  name                         = "peer-hub-to-identity-${var.short_name}"
  resource_group_name          = var.hub_resource_group_name
  virtual_network_name         = var.hub_vnet_name
  remote_virtual_network_id    = azurerm_virtual_network.identity.id
  allow_virtual_network_access = true
  allow_forwarded_traffic      = true
  allow_gateway_transit        = false
  use_remote_gateways          = false

  depends_on = [azurerm_virtual_network_peering.identity_to_hub]
}
