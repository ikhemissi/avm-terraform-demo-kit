# Offline checks of the company rules (mocked providers, no Azure access).
mock_provider "azapi" {
  mock_data "azapi_client_config" {
    defaults = {
      subscription_id = "00000000-0000-0000-0000-000000000000"
      tenant_id       = "00000000-0000-0000-0000-000000000000"
    }
  }
}

mock_provider "azurerm" {}

variables {
  app_name          = "billing"
  environment       = "dev"
  resource_group_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test"
}

run "names_the_vault_after_the_company_convention" {
  command = plan

  assert {
    condition     = output.name == "kv-cto-billing-dev-001"
    error_message = "The key vault name must be kv-<prefix>-<app>-<env>-<instance>."
  }
}

run "rejects_an_unknown_environment" {
  command = plan

  variables {
    environment = "prod"
  }

  expect_failures = [var.environment]
}
