# Offline checks of the composition (mocked providers, no Azure access).
mock_provider "azapi" {
  mock_data "azapi_client_config" {
    defaults = {
      subscription_id = "00000000-0000-0000-0000-000000000000"
      tenant_id       = "00000000-0000-0000-0000-000000000000"
    }
  }

  # The AVM modules resolve role names to IDs with a role definition list when role assignments are given.
  mock_data "azapi_resource_list" {
    defaults = {
      output = {
        results = [
          {
            id        = "/providers/Microsoft.Authorization/roleDefinitions/2a2b9908-6ea1-4ae2-8e65-a410df84e7d1"
            role_name = "Storage Blob Data Reader"
          },
          {
            id        = "/providers/Microsoft.Authorization/roleDefinitions/4633458b-17de-408a-b874-0445c86b69e6"
            role_name = "Key Vault Secrets User"
          },
        ]
      }
    }
  }
}

mock_provider "azurerm" {}

variables {
  app_name          = "billing"
  environment       = "prd"
  resource_group_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-app"
}

run "names_every_resource_after_the_company_convention" {
  command = plan

  assert {
    condition = (
      output.storage_account_name == "stctobillingprd001" &&
      module.key_vault.name == "kv-cto-billing-prd-001" &&
      module.conventions.names.identity == "id-cto-billing-prd-001"
    )
    error_message = "Storage, key vault and identity must follow the company naming convention."
  }
}

run "deploys_the_identity_in_the_given_resource_group" {
  command = plan

  assert {
    condition     = local.resource_group_name == "rg-app"
    error_message = "The identity must be created in the resource group of resource_group_id."
  }
}

run "rejects_an_unknown_environment" {
  command = plan

  variables {
    environment = "prod"
  }

  expect_failures = [var.environment]
}
