# providers.tf
terraform {
  required_version = ">= 1.6"

  # Remote state in Azure Storage - settings in backend.hcl
  backend "azurerm" {}

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.0"
    }
  }
}

provider "azurerm" {
  features {
    recovery_service {
      # On destroy: stop backup AND delete its recovery points, so the lab tears down cleanly.
      # In production you would leave these at their defaults (keep data).
      vm_backup_stop_protection_and_retain_data_on_destroy = false
      purge_protected_items_from_vault_on_destroy          = true
    }
  }
}
