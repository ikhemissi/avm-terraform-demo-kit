variable "resource_group_id" {
  description = "Resource group the platform team gave the application (TF_VAR_resource_group_id)."
  type        = string
}

variable "extra_tags" {
  description = "Tags the tenant's policies require, if any (TF_VAR_extra_tags, a JSON map)."
  type        = map(string)
  default     = {}
}
