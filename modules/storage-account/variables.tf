variable "name" {
  description = "The name of the Storage Account. Must be globally unique."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9]{3,24}$", var.name))
    error_message = "Storage account name must be between 3 and 24 characters long, contain only lowercase letters and numbers."
  }
}

variable "resource_group_name" {
  description = "The name of the resource group in which to create the Storage Account."
  type        = string

  validation {
    condition     = length(var.resource_group_name) >= 1 && length(var.resource_group_name) <= 90
    error_message = "Resource group name must be between 1 and 90 characters long."
  }
}

variable "location" {
  description = "The Azure region where the Storage Account should be created."
  type        = string

  validation {
    condition     = length(var.location) > 0
    error_message = "Location cannot be empty."
  }
}

variable "client_name" {
  description = "Name of the client for resource identification and naming."
  type        = string

  validation {
    condition     = length(var.client_name) >= 2 && length(var.client_name) <= 10 && can(regex("^[a-z0-9]+$", var.client_name))
    error_message = "Client name must be between 2 and 10 characters, contain only lowercase letters and numbers."
  }
}

variable "environment" {
  description = "Environment name (dev, test, staging, prod)."
  type        = string

  validation {
    condition     = contains(["dev", "test", "staging", "prod"], var.environment)
    error_message = "Environment must be one of: dev, test, staging, prod."
  }
}

variable "account_kind" {
  description = "The kind of storage account."
  type        = string
  default     = "StorageV2"

  validation {
    condition     = contains(["BlobStorage", "BlockBlobStorage", "FileStorage", "Storage", "StorageV2"], var.account_kind)
    error_message = "Account kind must be one of: BlobStorage, BlockBlobStorage, FileStorage, Storage, StorageV2."
  }
}

variable "account_tier" {
  description = "Defines the Tier to use for this storage account."
  type        = string
  default     = "Standard"

  validation {
    condition     = contains(["Standard", "Premium"], var.account_tier)
    error_message = "Account tier must be either Standard or Premium."
  }
}

variable "account_replication_type" {
  description = "Defines the type of replication to use for this storage account."
  type        = string
  default     = "LRS"

  validation {
    condition     = contains(["LRS", "GRS", "RAGRS", "ZRS", "GZRS", "RAGZRS"], var.account_replication_type)
    error_message = "Replication type must be one of: LRS, GRS, RAGRS, ZRS, GZRS, RAGZRS."
  }
}

variable "access_tier" {
  description = "Defines the access tier for BlobStorage, FileStorage and StorageV2 accounts."
  type        = string
  default     = "Hot"

  validation {
    condition     = contains(["Hot", "Cool"], var.access_tier)
    error_message = "Access tier must be either Hot or Cool."
  }
}

variable "min_tls_version" {
  description = "The minimum supported TLS version for the storage account."
  type        = string
  default     = "TLS1_2"

  validation {
    condition     = contains(["TLS1_2"], var.min_tls_version)
    error_message = "Minimum TLS version must be TLS1_2."
  }
}

variable "https_traffic_only_enabled" {
  description = "Boolean flag which forces HTTPS traffic only."
  type        = bool
  default     = true
}

variable "public_network_access_enabled" {
  description = "Whether the public network access is enabled."
  type        = bool
  default     = false
}

variable "allow_nested_items_to_be_public" {
  description = "Allow or disallow nested items to be public."
  type        = bool
  default     = false
}

variable "shared_access_key_enabled" {
  description = "Indicates whether the storage account permits requests to be authorized with the account access key."
  type        = bool
  default     = true
}

variable "default_to_oauth_authentication" {
  description = "Default to Azure Active Directory authorization in the Azure portal."
  type        = bool
  default     = true
}

variable "network_rules" {
  description = "Network access rules for the storage account."
  type = object({
    default_action             = string
    ip_rules                   = optional(list(string), [])
    virtual_network_subnet_ids = optional(list(string), [])
    bypass                     = optional(list(string), ["AzureServices"])
  })
  default = {
    default_action             = "Deny"
    ip_rules                   = []
    virtual_network_subnet_ids = []
    bypass                     = ["AzureServices"]
  }

  validation {
    condition     = contains(["Allow", "Deny"], var.network_rules.default_action)
    error_message = "Network rules default action must be either Allow or Deny."
  }
}

variable "infrastructure_encryption_enabled" {
  description = "Is infrastructure encryption enabled?"
  type        = bool
  default     = false
}

variable "customer_managed_key" {
  description = "Customer managed key configuration for storage account encryption."
  type = object({
    key_vault_key_id          = string
    user_assigned_identity_id = string
  })
  default = null
}

variable "blob_properties" {
  description = "Blob service properties for the storage account."
  type = object({
    versioning_enabled            = optional(bool, false)
    change_feed_enabled          = optional(bool, false)
    change_feed_retention_in_days = optional(number, null)
    default_service_version      = optional(string, null)
    last_access_time_enabled     = optional(bool, false)
    
    cors_rule = optional(list(object({
      allowed_headers    = list(string)
      allowed_methods    = list(string)
      allowed_origins    = list(string)
      exposed_headers    = list(string)
      max_age_in_seconds = number
    })), [])

    delete_retention_policy = optional(object({
      days                     = optional(number, 7)
      permanent_delete_enabled = optional(bool, false)
    }), null)

    container_delete_retention_policy = optional(object({
      days = optional(number, 7)
    }), null)
  })
  default = {}

  validation {
    condition = var.blob_properties.change_feed_retention_in_days == null || (
      var.blob_properties.change_feed_retention_in_days >= 1 && 
      var.blob_properties.change_feed_retention_in_days <= 146000
    )
    error_message = "Change feed retention days must be between 1 and 146000."
  }
}

variable "containers" {
  description = "Blob containers to create in the storage account."
  type = list(object({
    name                  = string
    container_access_type = optional(string, "private")
    metadata              = optional(map(string))
  }))
  default = []

  validation {
    condition = alltrue([
      for container in var.containers : contains(["blob", "container", "private"], container.container_access_type)
    ])
    error_message = "Container access type must be blob, container, or private."
  }
}

variable "file_shares" {
  description = "File shares to create in the storage account."
  type = list(object({
    name             = string
    quota            = number
    enabled_protocol = optional(string, "SMB")
    metadata         = optional(map(string))
    
    acl = optional(list(object({
      id          = string
      permissions = string
      start       = optional(string)
      expiry      = optional(string)
    })))
  }))
  default = []

  validation {
    condition = alltrue([
      for fs in var.file_shares : fs.quota >= 1 && fs.quota <= 102400
    ])
    error_message = "File share quota must be between 1 and 102400 GB."
  }
}

variable "queues" {
  description = "Storage queues to create in the storage account."
  type = list(object({
    name     = string
    metadata = optional(map(string))
  }))
  default = []
}

variable "tables" {
  description = "Storage tables to create in the storage account."
  type = list(object({
    name = string
    acl = optional(list(object({
      id          = string
      permissions = string
      start       = optional(string)
      expiry      = optional(string)
    })))
  }))
  default = []
}

variable "diagnostic_settings" {
  description = "Diagnostic settings for the storage account."
  type = object({
    name                           = optional(string, "storage-diagnostics")
    log_analytics_workspace_id     = optional(string, null)
    storage_account_id             = optional(string, null)
    eventhub_name                  = optional(string, null)
    eventhub_authorization_rule_id = optional(string, null)
    enabled_log_categories         = optional(list(string), ["StorageRead", "StorageWrite", "StorageDelete"])
    metric_categories              = optional(list(string), ["Transaction"])
  })
  default = {}
}

variable "private_endpoints" {
  description = "Private endpoints configuration for the storage account."
  type = map(object({
    subnet_resource_id                      = string
    subresource_name                        = optional(string, "blob")
    private_dns_zone_group_name             = optional(string, "default")
    private_dns_zone_resource_ids           = optional(list(string), [])
    application_security_group_resource_ids = optional(list(string), [])
    private_service_connection_name         = optional(string, null)
    network_interface_name                  = optional(string, null)
    location                                = optional(string, null)
    resource_group_name                     = optional(string, null)
    ip_configurations = optional(list(object({
      name               = string
      private_ip_address = string
    })), [])
  }))
  default = {}
}

variable "managed_identities" {
  description = "Managed identities for the storage account."
  type = object({
    system_assigned            = optional(bool, false)
    user_assigned_resource_ids = optional(set(string), [])
  })
  default = {}
}

variable "role_assignments" {
  description = "Role assignments for the storage account."
  type = map(object({
    role_definition_id_or_name             = string
    principal_id                           = string
    description                            = optional(string, null)
    skip_service_principal_aad_check       = optional(bool, false)
    condition                              = optional(string, null)
    condition_version                      = optional(string, null)
    delegated_managed_identity_resource_id = optional(string, null)
    principal_type                         = optional(string, null)
  }))
  default = {}
}

variable "tags" {
  description = "A mapping of tags to assign to the Storage Account."
  type        = map(string)
  default     = {}
}

variable "enable_telemetry" {
  description = "This variable controls whether or not telemetry is enabled for the module."
  type        = bool
  default     = true
}

variable "cross_tenant_replication_enabled" {
  description = "Should cross tenant replication be enabled?"
  type        = bool
  default     = false
}

variable "edge_zone" {
  description = "Specifies the Edge Zone within the Azure Region where this Storage Account should exist."
  type        = string
  default     = null
}

variable "large_file_share_enabled" {
  description = "Are Large File Shares Enabled?"
  type        = bool
  default     = false
}

variable "nfsv3_enabled" {
  description = "Is NFSv3 protocol enabled?"
  type        = bool
  default     = false
}

variable "is_hns_enabled" {
  description = "Is Hierarchical Namespace enabled? This can be used with Azure Data Lake Storage Gen 2."
  type        = bool
  default     = false
}

variable "sftp_enabled" {
  description = "Boolean, enable SFTP for the Storage Account."
  type        = bool
  default     = false
}