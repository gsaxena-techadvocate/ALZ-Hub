# ============================================================
# Azure Firewall Public IP
# ============================================================

resource "azurerm_public_ip" "firewall" {
  name                 = "pip-afw-hub-${var.short_name}"
  location             = var.location
  resource_group_name  = var.resource_group_name
  allocation_method    = "Static"
  sku                  = "Standard"
  zones                = var.availability_zones
  ddos_protection_mode = "Disabled"
  tags                 = var.tags

  lifecycle {
    # ip_tags is set by Azure (routing preference) and cannot be removed
    # without forcing PIP replacement, which would fail while Firewall holds it.
    ignore_changes = [ip_tags]
  }
}

# ============================================================
# Firewall Policy
# ============================================================

resource "azurerm_firewall_policy" "hub" {
  name                     = "afwp-hub-${var.short_name}"
  location                 = var.location
  resource_group_name      = var.resource_group_name
  sku                      = var.sku_tier
  threat_intelligence_mode = var.threat_intel_mode

  # DNS proxy forwards DNS queries through the firewall — enables FQDN-based network rules
  dns {
    proxy_enabled = var.dns_proxy_enabled
  }

  tags = var.tags
}

# ============================================================
# Base Rule Collection Group
# Priority 100 — platform-wide rules applied in every hub
# ============================================================

resource "azurerm_firewall_policy_rule_collection_group" "base_rules" {
  name               = "rcg-base-hub-${var.short_name}"
  firewall_policy_id = azurerm_firewall_policy.hub.id
  priority           = 100

  # ---- Network Rule Collections ----

  network_rule_collection {
    name     = "nrc-allow-dns"
    priority = 100
    action   = "Allow"

    rule {
      name                  = "allow-dns-udp"
      protocols             = ["UDP"]
      source_addresses      = ["*"]
      destination_addresses = ["*"]
      destination_ports     = ["53"]
    }

    rule {
      name                  = "allow-dns-tcp"
      protocols             = ["TCP"]
      source_addresses      = ["*"]
      destination_addresses = ["*"]
      destination_ports     = ["53"]
    }
  }

  network_rule_collection {
    name     = "nrc-allow-azure-infra"
    priority = 200
    action   = "Allow"

    rule {
      name                  = "allow-azure-monitor"
      protocols             = ["TCP"]
      source_addresses      = ["*"]
      destination_addresses = ["AzureMonitor"]
      destination_ports     = ["443"]
    }

    rule {
      name                  = "allow-azure-active-directory"
      protocols             = ["TCP"]
      source_addresses      = ["*"]
      destination_addresses = ["AzureActiveDirectory"]
      destination_ports     = ["443"]
    }

    rule {
      name                  = "allow-storage"
      protocols             = ["TCP"]
      source_addresses      = ["*"]
      destination_addresses = ["Storage"]
      destination_ports     = ["443"]
    }

    rule {
      name                  = "allow-key-vault"
      protocols             = ["TCP"]
      source_addresses      = ["*"]
      destination_addresses = ["AzureKeyVault"]
      destination_ports     = ["443"]
    }

    rule {
      name                  = "allow-azure-resource-manager"
      protocols             = ["TCP"]
      source_addresses      = ["*"]
      destination_addresses = ["AzureResourceManager"]
      destination_ports     = ["443"]
    }
  }

  # ---- Application Rule Collections (Standard/Premium SKU) ----

  application_rule_collection {
    name     = "arc-allow-windows-update"
    priority = 300
    action   = "Allow"

    rule {
      name             = "allow-windows-update"
      source_addresses = ["*"]

      destination_fqdn_tags = [
        "WindowsUpdate",
        "WindowsDiagnostics",
        "MicrosoftActiveProtectionService"
      ]

      protocols {
        type = "Https"
        port = 443
      }
      protocols {
        type = "Http"
        port = 80
      }
    }
  }

  application_rule_collection {
    name     = "arc-allow-azure-mgmt"
    priority = 310
    action   = "Allow"

    rule {
      name             = "allow-azure-portal"
      source_addresses = ["*"]

      destination_fqdns = [
        "portal.azure.com",
        "management.azure.com",
        "login.microsoftonline.com",
        "graph.microsoft.com"
      ]

      protocols {
        type = "Https"
        port = 443
      }
    }
  }
}

# ============================================================
# Azure Firewall
# ============================================================

resource "azurerm_firewall" "hub" {
  name                = "afw-hub-${var.short_name}"
  location            = var.location
  resource_group_name = var.resource_group_name
  sku_name            = "AZFW_VNet"
  sku_tier            = var.sku_tier
  zones               = var.availability_zones
  firewall_policy_id  = azurerm_firewall_policy.hub.id

  ip_configuration {
    name                 = "ipconfig-hub-${var.short_name}"
    subnet_id            = var.firewall_subnet_id
    public_ip_address_id = azurerm_public_ip.firewall.id
  }

  tags = var.tags
}
