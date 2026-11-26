# Offline checks of the conventions (mocked provider, no Azure access).
mock_provider "azapi" {
  mock_data "azapi_client_config" {
    defaults = {
      subscription_id = "11111111-1111-1111-1111-111111111111"
    }
  }
}

variables {
  app_name    = "billing"
  environment = "dev"
  instance    = "001"
}

run "builds_platform_ids_in_the_callers_subscription" {
  command = plan

  assert {
    # The names come from settings.tf, which scripts/demo-repos.sh rewrites: only the subscription is fixed here.
    condition     = output.platform.private_endpoint_subnet_id == "/subscriptions/11111111-1111-1111-1111-111111111111/resourceGroups/${local.platform_names.resource_group}/providers/Microsoft.Network/virtualNetworks/${local.platform_names.virtual_network}/subnets/${local.platform_names.private_endpoint_subnet}"
    error_message = "The private endpoint subnet ID must be built from the caller's subscription and the platform's names."
  }
}
