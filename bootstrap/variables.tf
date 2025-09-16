variable "storage_account_name" {
  description = "Name of the storage account for Terraform backend"
  type        = string
  default     = "tfstatewealthdynamics"

  validation {
    condition     = can(regex("^[a-z0-9]{3,24}$", var.storage_account_name))
    error_message = "Storage account name must be 3-24 characters, lowercase letters and numbers only."
  }
}