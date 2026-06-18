# ============================================================
# Resource Group
# ============================================================

resource "azurerm_resource_group" "hub" {
  name     = "rg-hub-${var.short_name}"
  location = var.location
  tags     = var.tags
}

# ============================================================
# Hub Virtual Network
# ============================================================

resource "azurerm_virtual_network" "hub" {
  name                = "vnet-hub-${var.short_name}"
  location            = azurerm_resource_group.hub.location
  resource_group_name = azurerm_resource_group.hub.name
  address_space       = var.address_space
  tags                = var.tags
}

# ============================================================
# Subnets
# ============================================================

# Required for Azure Firewall — name must be exactly "AzureFirewallSubnet"
resource "azurerm_subnet" "firewall" {
  count = var.deploy_firewall_subnet ? 1 : 0

  name                 = "AzureFirewallSubnet"
  resource_group_name  = azurerm_resource_group.hub.name
  virtual_network_name = azurerm_virtual_network.hub.name
  address_prefixes     = [var.firewall_subnet_prefix]
}

# Reserved for VPN / ExpressRoute Gateway — name must be exactly "GatewaySubnet"
resource "azurerm_subnet" "gateway" {
  count = var.deploy_gateway_subnet ? 1 : 0

  name                 = "GatewaySubnet"
  resource_group_name  = azurerm_resource_group.hub.name
  virtual_network_name = azurerm_virtual_network.hub.name
  address_prefixes     = [var.gateway_subnet_prefix]
}

# Required for Azure Bastion — name must be exactly "AzureBastionSubnet"
resource "azurerm_subnet" "bastion" {
  count = var.deploy_bastion ? 1 : 0

  name                 = "AzureBastionSubnet"
  resource_group_name  = azurerm_resource_group.hub.name
  virtual_network_name = azurerm_virtual_network.hub.name
  address_prefixes     = [var.bastion_subnet_prefix]
}

# Management / jump-box subnet
resource "azurerm_subnet" "management" {
  name                 = "snet-management-${var.short_name}"
  resource_group_name  = azurerm_resource_group.hub.name
  virtual_network_name = azurerm_virtual_network.hub.name
  address_prefixes     = [var.management_subnet_prefix]
}

# ============================================================
# Network Security Group for Management Subnet
# ============================================================

resource "azurerm_network_security_group" "management" {
  name                = "nsg-management-${var.short_name}"
  location            = azurerm_resource_group.hub.location
  resource_group_name = azurerm_resource_group.hub.name
  tags                = var.tags

  # Allow SSH / RDP inbound only from Bastion subnet
  security_rule {
    name                       = "Allow-SSH-From-Bastion"
    priority                   = 100
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "22"
    source_address_prefix      = var.bastion_subnet_prefix
    destination_address_prefix = var.management_subnet_prefix
  }

  security_rule {
    name                       = "Allow-RDP-From-Bastion"
    priority                   = 110
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "3389"
    source_address_prefix      = var.bastion_subnet_prefix
    destination_address_prefix = var.management_subnet_prefix
  }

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

resource "azurerm_subnet_network_security_group_association" "management" {
  subnet_id                 = azurerm_subnet.management.id
  network_security_group_id = azurerm_network_security_group.management.id
}

# ============================================================
# Hub Route Table
# Spokes associate their subnets with this table so traffic
# flows through Azure Firewall.  Default route is added by the
# root module after the firewall private IP is known.
# ============================================================

resource "azurerm_route_table" "hub" {
  name                          = "rt-hub-${var.short_name}"
  location                      = azurerm_resource_group.hub.location
  resource_group_name           = azurerm_resource_group.hub.name
  bgp_route_propagation_enabled = false
  tags                          = var.tags
}

# ============================================================
# Azure Bastion
# ============================================================

resource "azurerm_public_ip" "bastion" {
  count = var.deploy_bastion ? 1 : 0

  name                  = "pip-bastion-hub-${var.short_name}"
  location              = azurerm_resource_group.hub.location
  resource_group_name   = azurerm_resource_group.hub.name
  allocation_method     = "Static"
  sku                   = "Standard"
  ddos_protection_mode  = "Disabled"
  tags                  = var.tags
}

resource "azurerm_bastion_host" "hub" {
  count = var.deploy_bastion ? 1 : 0

  name                = "bas-hub-${var.short_name}"
  location            = azurerm_resource_group.hub.location
  resource_group_name = azurerm_resource_group.hub.name
  sku                 = var.bastion_sku

  ip_configuration {
    name                 = "ipconfig-bastion"
    subnet_id            = azurerm_subnet.bastion[0].id
    public_ip_address_id = azurerm_public_ip.bastion[0].id
  }

  tags = var.tags
}
