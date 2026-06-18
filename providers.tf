terraform {
  required_version = ">= 1.5.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.0"
    }
  }

  # Uncomment and configure to store state in Azure Storage
  # backend "azurerm" {
  #   resource_group_name  = "rg-tfstate"
  #   storage_account_name = "sttfstateXXXXX"
  #   container_name       = "tfstate"
  #   key                  = "alz-hub.tfstate"
  # }
}

provider "azurerm" {
  subscription_id = var.connectivity_subscription_id

  features {
    resource_group {
      prevent_deletion_if_contains_resources = true
    }
  }
}

# Identity subscription provider — used by the identity_spoke module.
# When identity_vnets = {} this provider is never called but must be declared.
provider "azurerm" {
  alias           = "identity"
  subscription_id = var.identity_subscription_id

  features {
    resource_group {
      prevent_deletion_if_contains_resources = true
    }
  }
}
