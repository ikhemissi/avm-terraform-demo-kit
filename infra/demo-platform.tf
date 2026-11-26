# What the platform team owns in the demo: the network and private DNS zones every workload joins, the resource group
# the application team deploys into, the Terraform state of that team, and the identity its GitHub workflow signs in as
# (OpenID Connect, no secret). The company modules read these values; the application repository never sees them.

variable "app_repo_oidc_subject_prefix" {
  description = "Subject prefix of the application repository's OIDC tokens (APP_REPO_OIDC_SUBJECT_PREFIX), read from GitHub by scripts/demo-repos.sh. Empty: no federated credential yet."
  type        = string
  default     = ""
}

locals {
  app_state_container = "app-billing"

  # The deployer may only grant these roles (the ones the company modules assign to workload identities).
  assignable_role_ids = [
    "2a2b9908-6ea1-4ae2-8e65-a410df84e7d1", # Storage Blob Data Reader
    "4633458b-17de-408a-b874-0445c86b69e6", # Key Vault Secrets User
  ]
  assignable_role_list = join(", ", local.assignable_role_ids)
  role_assignment_condition = join(" AND ", [
    "((!(ActionMatches{'Microsoft.Authorization/roleAssignments/write'})) OR (@Request[Microsoft.Authorization/roleAssignments:RoleDefinitionId] ForAnyOfAnyValues:GuidEquals {${local.assignable_role_list}}))",
    "((!(ActionMatches{'Microsoft.Authorization/roleAssignments/delete'})) OR (@Resource[Microsoft.Authorization/roleAssignments:RoleDefinitionId] ForAnyOfAnyValues:GuidEquals {${local.assignable_role_list}}))",
  ])

  app_repo_oidc_subjects = var.app_repo_oidc_subject_prefix == "" ? {} : {
    main         = "${var.app_repo_oidc_subject_prefix}:ref:refs/heads/main"
    pull-request = "${var.app_repo_oidc_subject_prefix}:pull_request"
  }

  private_dns_zones = {
    blob  = "privatelink.blob.core.windows.net"
    vault = "privatelink.vaultcore.azure.net"
  }
}

# --- Network shared by every workload -------------------------------------------------------------------------------

resource "azurerm_virtual_network" "platform" {
  name                = "vnet-${var.environment_name}"
  resource_group_name = azurerm_resource_group.main.name
  location            = var.location
  address_space       = ["10.42.0.0/16"]
  tags                = local.tags
}

resource "azurerm_subnet" "private_endpoints" {
  name                 = "snet-private-endpoints"
  resource_group_name  = azurerm_resource_group.main.name
  virtual_network_name = azurerm_virtual_network.platform.name
  address_prefixes     = ["10.42.1.0/24"]
}

resource "azurerm_private_dns_zone" "platform" {
  for_each            = local.private_dns_zones
  name                = each.value
  resource_group_name = azurerm_resource_group.main.name
  tags                = local.tags
}

resource "azurerm_private_dns_zone_virtual_network_link" "platform" {
  for_each              = local.private_dns_zones
  name                  = "link-${var.environment_name}"
  resource_group_name   = azurerm_resource_group.main.name
  private_dns_zone_name = azurerm_private_dns_zone.platform[each.key].name
  virtual_network_id    = azurerm_virtual_network.platform.id
  tags                  = local.tags
}

# --- Where the application team deploys, and its Terraform state ----------------------------------------------------

resource "azurerm_resource_group" "app" {
  name     = "rg-${var.environment_name}-app"
  location = var.location
  tags     = local.tags
}

resource "azurerm_storage_account" "app_state" {
  name                            = "st${local.compact_name}tf${local.token}"
  resource_group_name             = azurerm_resource_group.main.name
  location                        = var.location
  account_tier                    = "Standard"
  account_replication_type        = "LRS"
  shared_access_key_enabled       = false
  allow_nested_items_to_be_public = false
  min_tls_version                 = "TLS1_2"
  tags                            = local.tags
}

resource "azurerm_storage_container" "app_state" {
  name               = local.app_state_container
  storage_account_id = azurerm_storage_account.app_state.id
}

# --- The identity the application repository's workflow signs in as --------------------------------------------------

resource "azurerm_user_assigned_identity" "app_deployer" {
  name                = "id-${var.environment_name}-app-deployer"
  resource_group_name = azurerm_resource_group.main.name
  location            = var.location
  tags                = local.tags
}

resource "azurerm_federated_identity_credential" "app_deployer" {
  for_each                  = local.app_repo_oidc_subjects
  name                      = "github-${each.key}"
  user_assigned_identity_id = azurerm_user_assigned_identity.app_deployer.id
  issuer                    = "https://token.actions.githubusercontent.com"
  audience                  = ["api://AzureADTokenExchange"]
  subject                   = each.value
}

resource "azurerm_role_assignment" "app_deployer_contributor" {
  scope                = azurerm_resource_group.app.id
  role_definition_name = "Contributor"
  principal_id         = azurerm_user_assigned_identity.app_deployer.principal_id
  principal_type       = "ServicePrincipal"
}

# The company modules grant workload identities their data roles; the condition limits the deployer to those roles.
resource "azurerm_role_assignment" "app_deployer_role_assignments" {
  scope                = azurerm_resource_group.app.id
  role_definition_name = "Role Based Access Control Administrator"
  principal_id         = azurerm_user_assigned_identity.app_deployer.principal_id
  principal_type       = "ServicePrincipal"
  condition_version    = "2.0"
  condition            = local.role_assignment_condition
}

# Contributor cannot manage locks (Microsoft.Authorization/*): the company modules' optional delete lock needs this.
resource "azurerm_role_definition" "lock_manager" {
  name        = "Lock Manager (${var.environment_name})"
  scope       = azurerm_resource_group.app.id
  description = "Create and delete management locks in the application's resource group."

  permissions {
    actions = ["Microsoft.Authorization/locks/read", "Microsoft.Authorization/locks/write", "Microsoft.Authorization/locks/delete"]
  }

  assignable_scopes = [azurerm_resource_group.app.id]
}

resource "azurerm_role_assignment" "app_deployer_locks" {
  scope              = azurerm_resource_group.app.id
  role_definition_id = azurerm_role_definition.lock_manager.role_definition_resource_id
  principal_id       = azurerm_user_assigned_identity.app_deployer.principal_id
  principal_type     = "ServicePrincipal"
}

# Private endpoints join the subnet and register in the zones: join rights there, nothing else in the platform.
resource "azurerm_role_assignment" "app_deployer_subnet" {
  scope                = azurerm_subnet.private_endpoints.id
  role_definition_name = "Network Contributor"
  principal_id         = azurerm_user_assigned_identity.app_deployer.principal_id
  principal_type       = "ServicePrincipal"
}

resource "azurerm_role_assignment" "app_deployer_dns_zones" {
  for_each             = local.private_dns_zones
  scope                = azurerm_private_dns_zone.platform[each.key].id
  role_definition_name = "Private DNS Zone Contributor"
  principal_id         = azurerm_user_assigned_identity.app_deployer.principal_id
  principal_type       = "ServicePrincipal"
}

resource "azurerm_role_assignment" "app_deployer_logs" {
  scope                = module.monitoring.log_analytics_workspace_id
  role_definition_name = "Log Analytics Contributor"
  principal_id         = azurerm_user_assigned_identity.app_deployer.principal_id
  principal_type       = "ServicePrincipal"
}

resource "azurerm_role_assignment" "app_state" {
  for_each = {
    app-deployer = azurerm_user_assigned_identity.app_deployer.principal_id
    presenter    = data.azurerm_client_config.current.object_id # plans the application locally during the demo
  }
  scope                = azurerm_storage_container.app_state.id
  role_definition_name = "Storage Blob Data Contributor"
  principal_id         = each.value
}

output "APP_RESOURCE_GROUP_ID" { value = azurerm_resource_group.app.id }
output "APP_DEPLOYER_CLIENT_ID" { value = azurerm_user_assigned_identity.app_deployer.client_id }
output "APP_STATE_RESOURCE_GROUP" { value = azurerm_resource_group.main.name }
output "APP_STATE_STORAGE_ACCOUNT" { value = azurerm_storage_account.app_state.name }
output "APP_STATE_CONTAINER" { value = azurerm_storage_container.app_state.name }
output "PRIVATE_ENDPOINT_SUBNET_ID" { value = azurerm_subnet.private_endpoints.id }
output "BLOB_PRIVATE_DNS_ZONE_ID" { value = azurerm_private_dns_zone.platform["blob"].id }
output "VAULT_PRIVATE_DNS_ZONE_ID" { value = azurerm_private_dns_zone.platform["vault"].id }
output "LOG_ANALYTICS_WORKSPACE_ID" { value = module.monitoring.log_analytics_workspace_id }

# Names the company modules read (modules-repo/modules/conventions/settings.tf, written by scripts/demo-repos.sh).
output "PLATFORM_VIRTUAL_NETWORK_NAME" { value = azurerm_virtual_network.platform.name }
output "PLATFORM_PRIVATE_ENDPOINT_SUBNET_NAME" { value = azurerm_subnet.private_endpoints.name }
output "PLATFORM_LOG_ANALYTICS_WORKSPACE_NAME" { value = element(split("/", module.monitoring.log_analytics_workspace_id), 8) }
