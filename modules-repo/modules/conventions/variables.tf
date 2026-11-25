variable "app_name" {
  description = "Short application name. The calling module validates it."
  type        = string
}

variable "environment" {
  description = "Company environment. The calling module validates it."
  type        = string
}

variable "instance" {
  description = "Instance suffix, 3 digits. The calling module validates it."
  type        = string
}

variable "extra_tags" {
  description = "Tags added by the caller (e.g. tags a tenant's policies require). Company tags win on conflict."
  type        = map(string)
  default     = {}
}
