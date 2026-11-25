output "name" {
  description = "Key vault name."
  value       = module.conventions.names.key_vault
}

output "resource_id" {
  description = "Key vault resource ID."
  value       = module.key_vault.resource_id
}

output "uri" {
  description = "Key vault URI, for the workload's configuration."
  value       = module.key_vault.uri
}
