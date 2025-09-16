variable "allowed_ip_addresses" {
  description = "List of IP addresses allowed to access the storage accounts"
  type        = list(string)
  default     = []
  
  validation {
    condition = alltrue([
      for ip in var.allowed_ip_addresses : can(cidrhost(ip, 0))
    ])
    error_message = "All IP addresses must be valid CIDR blocks (e.g., '203.0.113.0/24' or '198.51.100.10/32')."
  }
}

variable "allowed_subnet_ids" {
  description = "List of subnet resource IDs allowed to access the storage accounts"
  type        = list(string)
  default     = []
  
  validation {
    condition = alltrue([
      for subnet_id in var.allowed_subnet_ids : can(regex("^/subscriptions/[^/]+/resourceGroups/[^/]+/providers/Microsoft.Network/virtualNetworks/[^/]+/subnets/[^/]+$", subnet_id))
    ])
    error_message = "All subnet IDs must be valid Azure subnet resource IDs."
  }
}

variable "log_analytics_workspace_id" {
  description = "Resource ID of the Log Analytics workspace for diagnostic settings"
  type        = string
  default     = null
  
  validation {
    condition = var.log_analytics_workspace_id == null || can(regex("^/subscriptions/[^/]+/resourceGroups/[^/]+/providers/Microsoft.OperationalInsights/workspaces/[^/]+$", var.log_analytics_workspace_id))
    error_message = "Log Analytics workspace ID must be a valid Azure resource ID or null."
  }
}

variable "additional_tags" {
  description = "Additional tags to apply to all resources in the production environment"
  type        = map(string)
  default     = {}
}

variable "enable_advanced_monitoring" {
  description = "Whether to enable advanced monitoring features for the production environment"
  type        = bool
  default     = true
}

variable "custom_retention_days" {
  description = "Custom retention days for production data (overrides default production lifecycle settings)"
  type = object({
    cool_after_days   = optional(number, 30)
    archive_after_days = optional(number, 90)
    delete_after_days = optional(number, 2555)
  })
  default = {
    cool_after_days   = 30
    archive_after_days = 90
    delete_after_days = 2555
  }
  
  validation {
    condition     = var.custom_retention_days.cool_after_days > 0 && var.custom_retention_days.cool_after_days <= 365
    error_message = "Cool after days must be between 1 and 365."
  }
  
  validation {
    condition     = var.custom_retention_days.archive_after_days > var.custom_retention_days.cool_after_days
    error_message = "Archive after days must be greater than cool after days."
  }
  
  validation {
    condition     = var.custom_retention_days.delete_after_days > var.custom_retention_days.archive_after_days
    error_message = "Delete after days must be greater than archive after days."
  }
}