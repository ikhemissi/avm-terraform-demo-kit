# Platform values, decided once by the platform team: names only, no IDs (the platform is in the caller's subscription).
# scripts/demo-repos.sh rewrites this file with the names of the deployed platform (azd environment values).

locals {
  company_prefix    = "cto"
  allowed_locations = ["francecentral", "swedencentral"]

  platform_names = {
    resource_group          = "rg-platform"
    virtual_network         = "vnet-platform"
    private_endpoint_subnet = "snet-private-endpoints"
    log_analytics_workspace = "log-platform"
  }
}
