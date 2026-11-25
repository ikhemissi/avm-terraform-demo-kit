# A workload's landing zone in one call: its managed identity, a private storage account it reads blobs from and a
# private key vault it reads secrets from, all with company names, tags, network and logs. It composes the company's
# storage and key-vault modules with the identity Azure Verified Module, so a project states what it needs, not how.
# Inputs are validated here, so a project sees the company rule at the module it calls.

module "conventions" {
  source = "../conventions"

  app_name    = var.app_name
  environment = var.environment
  instance    = var.instance
  extra_tags  = var.extra_tags
}

locals {
  # The identity module takes a resource group name; /subscriptions/<id>/resourceGroups/<name>.
  resource_group_name = split("/", var.resource_group_id)[4]
}

module "identity" {
  source  = "Azure/avm-res-managedidentity-userassignedidentity/azurerm"
  version = "0.6.0"

  name                = module.conventions.names.identity
  location            = var.location
  resource_group_name = local.resource_group_name
  tags                = module.conventions.tags
  enable_telemetry    = false
}

module "storage" {
  source = "../storage"

  app_name          = var.app_name
  environment       = var.environment
  instance          = var.instance
  location          = var.location
  resource_group_id = var.resource_group_id
  extra_tags        = var.extra_tags
  blob_readers      = { workload = module.identity.principal_id }
}

module "key_vault" {
  source = "../key-vault"

  app_name          = var.app_name
  environment       = var.environment
  instance          = var.instance
  location          = var.location
  resource_group_id = var.resource_group_id
  extra_tags        = var.extra_tags
  secret_readers    = { workload = module.identity.principal_id }
}
