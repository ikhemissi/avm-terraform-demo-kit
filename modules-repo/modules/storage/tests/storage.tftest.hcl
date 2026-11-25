# Offline checks of the company rules (mocked providers, no Azure access).
mock_provider "azapi" {
  mock_data "azapi_client_config" {
    defaults = {
      subscription_id = "00000000-0000-0000-0000-000000000000"
      tenant_id       = "00000000-0000-0000-0000-000000000000"
    }
  }
}

variables {
  app_name          = "billing"
  environment       = "dev"
  resource_group_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-test"
}

run "names_the_account_after_the_company_convention" {
  command = plan

  assert {
    condition     = output.name == "stctobillingdev001"
    error_message = "The storage account name must be st<prefix><app><env><instance>."
  }
}

run "tags_the_account_with_the_company_tags" {
  command = plan

  variables {
    extra_tags = { CostCenter = "1234", env = "overridden" }
  }

  assert {
    condition     = module.conventions.tags.env == "dev" && module.conventions.tags.CostCenter == "1234"
    error_message = "Company tags must be applied and win over the caller's tags."
  }
}

run "rejects_an_unknown_environment" {
  command = plan

  variables {
    environment = "prod"
  }

  expect_failures = [var.environment]
}

run "rejects_an_invalid_app_name" {
  command = plan

  variables {
    app_name = "Billing_App"
  }

  expect_failures = [var.app_name]
}

run "rejects_a_region_outside_the_company_regions" {
  command = plan

  variables {
    location = "eastus"
  }

  expect_failures = [var.location]
}
