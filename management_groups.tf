# ============================================================
# Data Sources
# ============================================================

data "azurerm_client_config" "current" {}

# Resolve root management group — use tenant ID when "root" is specified
data "azurerm_management_group" "root" {
  name = var.root_management_group_id == "root" ? data.azurerm_client_config.current.tenant_id : var.root_management_group_id
}

# ============================================================
# Platform Management Group  (top of the ALZ Platform hierarchy)
# ============================================================

resource "azurerm_management_group" "platform" {
  name                       = "${var.prefix}-platform"
  display_name               = "${upper(var.prefix)} - Platform"
  parent_management_group_id = data.azurerm_management_group.root.id
}

# ============================================================
# Connectivity Management Group
# ============================================================

resource "azurerm_management_group" "connectivity" {
  name                       = "${var.prefix}-connectivity"
  display_name               = "${upper(var.prefix)} - Connectivity"
  parent_management_group_id = azurerm_management_group.platform.id
}

# ============================================================
# Identity Management Group
# ============================================================

resource "azurerm_management_group" "identity" {
  name                       = "${var.prefix}-identity"
  display_name               = "${upper(var.prefix)} - Identity"
  parent_management_group_id = azurerm_management_group.platform.id
}

# ============================================================
# Management Management Group
# ============================================================

resource "azurerm_management_group" "management" {
  name                       = "${var.prefix}-management"
  display_name               = "${upper(var.prefix)} - Management"
  parent_management_group_id = azurerm_management_group.platform.id
}

# ============================================================
# Associate the connectivity subscription with the Connectivity MG
# ============================================================

resource "azurerm_management_group_subscription_association" "connectivity" {
  management_group_id = azurerm_management_group.connectivity.id
  subscription_id     = "/subscriptions/${var.connectivity_subscription_id}"
}
