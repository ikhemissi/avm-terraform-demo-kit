output "names" {
  description = "Resource names, by kind, following the company convention."
  value = {
    storage_account = "st${local.company_prefix}${var.app_name}${var.environment}${var.instance}"
    key_vault       = "kv-${local.company_prefix}-${local.name_suffix}"
    identity        = "id-${local.company_prefix}-${local.name_suffix}"
  }
}

output "tags" {
  description = "Tags every resource carries."
  value       = merge(var.extra_tags, local.company_tags)
}

output "platform" {
  description = "The platform's shared resources: private endpoint subnet, private DNS zones, central Log Analytics."
  value       = local.platform
}

output "allowed_locations" {
  description = "Regions the company deploys to."
  value       = local.allowed_locations
}
