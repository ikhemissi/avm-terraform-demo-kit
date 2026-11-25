output "name" {
  description = "Storage account name."
  value       = module.conventions.names.storage_account
}

output "resource_id" {
  description = "Storage account resource ID."
  value       = module.storage_account.resource_id
}
