# Company storage account: a private blob endpoint in the platform's network, blob logs to the central workspace,
# Entra ID-only access (AVM's default: no shared keys) and company names and tags. Built on the Azure Verified Module,
# pinned: upgrading it is a reviewed change of this repository, released as a new version.

module "conventions" {
  source = "../conventions"

  app_name    = var.app_name
  environment = var.environment
  instance    = var.instance
  extra_tags  = var.extra_tags
}

locals {
  platform = module.conventions.platform
}

module "storage_account" {
  source  = "Azure/avm-res-storage-storageaccount/azurerm"
  version = "0.11.0"

  name      = module.conventions.names.storage_account
  location  = var.location
  parent_id = var.resource_group_id
  tags      = module.conventions.tags

  # Decided once for every team (docs/DECISIONS.md in the kit): no subscription-wide rights for deployers.
  enable_telemetry = false

  private_endpoints = {
    blob = {
      subnet_resource_id            = local.platform.private_endpoint_subnet_id
      subresource_name              = "blob"
      private_dns_zone_resource_ids = [local.platform.blob_private_dns_zone_id]
      tags                          = module.conventions.tags
    }
  }

  diagnostic_settings_blob = {
    central = {
      name                  = "diag-central"
      workspace_resource_id = local.platform.log_analytics_workspace_id
      logs                  = [{ category_group = "allLogs" }]
    }
  }

  role_assignments = {
    for name, principal_id in var.blob_readers : name => {
      role_definition_id_or_name = "Storage Blob Data Reader"
      principal_id               = principal_id
    }
  }
}
