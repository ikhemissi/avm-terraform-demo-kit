variable "app_name" {
  description = "Short application name, 3-10 lowercase letters or digits (used in resource names)."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9]{3,10}$", var.app_name))
    error_message = "app_name must be 3-10 lowercase letters or digits."
  }
}

variable "environment" {
  description = "Company environment: dev, tst or prd."
  type        = string

  validation {
    condition     = contains(["dev", "tst", "prd"], var.environment)
    error_message = "environment must be dev, tst or prd."
  }
}

variable "instance" {
  description = "Instance suffix, 3 digits."
  type        = string
  default     = "001"

  validation {
    condition     = can(regex("^[0-9]{3}$", var.instance))
    error_message = "instance must be 3 digits."
  }
}

variable "location" {
  description = "Azure region, one of the company's regions."
  type        = string
  default     = "francecentral"

  validation {
    condition     = contains(["francecentral", "swedencentral"], var.location)
    error_message = "location must be one of the company's regions: francecentral, swedencentral."
  }
}

variable "resource_group_id" {
  description = "Resource ID of the resource group to deploy into."
  type        = string
}

variable "blob_readers" {
  description = "Principals granted Storage Blob Data Reader, by a name known at plan time (e.g. { app = <principal id> })."
  type        = map(string)
  default     = {}
}

variable "extra_tags" {
  description = "Tags added to the company tags (e.g. tags a tenant's policies require)."
  type        = map(string)
  default     = {}
}
