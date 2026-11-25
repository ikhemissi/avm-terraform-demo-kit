# The company's conventions, in one place: names, tags and the platform resources every module uses. No resources.
# settings.tf holds the platform's names; the IDs are built here from the caller's subscription.

data "azapi_client_config" "current" {}

locals {
  name_suffix = "${var.app_name}-${var.environment}-${var.instance}"

  company_tags = {
    app        = var.app_name
    env        = var.environment
    managed_by = "terraform"
    owner      = "platform-team"
  }

  platform_resource_group_id = "/subscriptions/${data.azapi_client_config.current.subscription_id}/resourceGroups/${local.platform_names.resource_group}"
  platform_network_id        = "${local.platform_resource_group_id}/providers/Microsoft.Network/virtualNetworks/${local.platform_names.virtual_network}"
  platform_dns_zones_id      = "${local.platform_resource_group_id}/providers/Microsoft.Network/privateDnsZones"

  platform = {
    private_endpoint_subnet_id = "${local.platform_network_id}/subnets/${local.platform_names.private_endpoint_subnet}"
    blob_private_dns_zone_id   = "${local.platform_dns_zones_id}/privatelink.blob.core.windows.net"
    vault_private_dns_zone_id  = "${local.platform_dns_zones_id}/privatelink.vaultcore.azure.net"
    log_analytics_workspace_id = "${local.platform_resource_group_id}/providers/Microsoft.OperationalInsights/workspaces/${local.platform_names.log_analytics_workspace}"
  }
}
