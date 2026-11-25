terraform {
  required_version = ">= 1.11"

  required_providers {
    azapi = {
      source  = "Azure/azapi"
      version = "~> 2.12"
    }
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.81"
    }
  }

  # State in the platform's storage account, Entra ID only. The account, its resource group and the container are
  # passed with -backend-config (see the workflow).
  backend "azurerm" {
    key              = "app-billing.tfstate"
    use_azuread_auth = true
  }
}

# Locally: az login. In GitHub Actions: OpenID Connect, from the ARM_* variables of the workflow; no secret.
provider "azapi" {}

provider "azurerm" {
  features {}
}
