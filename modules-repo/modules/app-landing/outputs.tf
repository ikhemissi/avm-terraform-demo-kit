output "identity_client_id" {
  description = "Client ID of the workload's managed identity, for its configuration."
  value       = module.identity.client_id
}

output "identity_resource_id" {
  description = "Resource ID of the workload's managed identity, to attach it to a compute resource."
  value       = module.identity.resource_id
}

output "storage_account_name" {
  description = "Name of the workload's storage account."
  value       = module.storage.name
}

output "key_vault_uri" {
  description = "URI of the workload's key vault."
  value       = module.key_vault.uri
}
