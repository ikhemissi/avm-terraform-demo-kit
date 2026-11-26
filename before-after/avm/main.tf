# Act 1, "after": the same storage account with the Azure Verified Module. The module's defaults already match the
# "before" settings (ZRS, TLS 1.2, no shared keys, no public network access, no public containers). Shown, not deployed.

terraform {
  required_providers {
    azapi = {
      source  = "Azure/azapi"
      version = "~> 2.12"
    }
  }
}

variable "resource_group_id" { type = string }
variable "location" { type = string }
variable "private_endpoint_subnet_id" { type = string }
variable "blob_private_dns_zone_id" { type = string }
variable "log_analytics_workspace_id" { type = string }
variable "app_principal_id" { type = string }

module "storage" {
  source  = "Azure/avm-res-storage-storageaccount/azurerm"
  version = "0.11.0"

  name             = "stctobillingprd001"
  location         = var.location
  parent_id        = var.resource_group_id
  tags             = { app = "billing", env = "prd" }
  enable_telemetry = false

  private_endpoints = {
    blob = {
      subnet_resource_id            = var.private_endpoint_subnet_id
      subresource_name              = "blob"
      private_dns_zone_resource_ids = [var.blob_private_dns_zone_id]
    }
  }

  diagnostic_settings_blob = {
    central = {
      name                  = "diag-central"
      workspace_resource_id = var.log_analytics_workspace_id
      logs                  = [{ category_group = "allLogs" }]
    }
  }

  role_assignments = {
    reader = {
      role_definition_id_or_name = "Storage Blob Data Reader"
      principal_id               = var.app_principal_id
    }
  }
}
