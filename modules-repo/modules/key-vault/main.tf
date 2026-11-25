# Company key vault: no public network access, a private endpoint in the platform's network, RBAC only, logs to the
# central workspace, Standard SKU, and purge protection in production only (so test vaults can be deleted for good).
# Built on the Azure Verified Module, pinned.

module "conventions" {
  source = "../conventions"

  app_name    = var.app_name
  environment = var.environment
  instance    = var.instance
  extra_tags  = var.extra_tags
}

data "azapi_client_config" "current" {}

locals {
  platform      = module.conventions.platform
  is_production = var.environment == "prd"
}

module "key_vault" {
  source  = "Azure/avm-res-keyvault-vault/azurerm"
  version = "0.13.2"

  name      = module.conventions.names.key_vault
  location  = var.location
  parent_id = var.resource_group_id
  tenant_id = data.azapi_client_config.current.tenant_id
  tags      = module.conventions.tags

  # Decided once for every team (docs/DECISIONS.md in the kit): no subscription-wide rights for deployers.
  enable_telemetry = false

  sku_name                      = "standard"
  public_network_access_enabled = false
  purge_protection_enabled      = local.is_production
  soft_delete_retention_days    = local.is_production ? 90 : 7

  private_endpoints = {
    vault = {
      subnet_resource_id            = local.platform.private_endpoint_subnet_id
      subresource_name              = "vault"
      private_dns_zone_resource_ids = [local.platform.vault_private_dns_zone_id]
      tags                          = module.conventions.tags
    }
  }

  diagnostic_settings = {
    central = {
      workspace_resource_id = local.platform.log_analytics_workspace_id
      log_groups            = ["allLogs"]
    }
  }

  role_assignments = {
    for name, principal_id in var.secret_readers : name => {
      role_definition_id_or_name = "Key Vault Secrets User"
      principal_id               = principal_id
    }
  }
}
