# Platform values, decided once by the platform team. scripts/demo-repos.sh rewrites this file with the values of the
# deployed platform (azd outputs); the zero GUIDs below keep the module testable offline.

locals {
  company_prefix    = "cto"
  allowed_locations = ["francecentral", "swedencentral"]

  platform = {
    private_endpoint_subnet_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-platform/providers/Microsoft.Network/virtualNetworks/vnet-platform/subnets/snet-private-endpoints"
    blob_private_dns_zone_id   = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-platform/providers/Microsoft.Network/privateDnsZones/privatelink.blob.core.windows.net"
    vault_private_dns_zone_id  = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-platform/providers/Microsoft.Network/privateDnsZones/privatelink.vaultcore.azure.net"
    log_analytics_workspace_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-platform/providers/Microsoft.OperationalInsights/workspaces/log-platform"
  }
}
