resource "random_string" "storage_suffix" {
  length  = 4
  upper   = false
  lower   = true
  numeric = true
  special = false

  keepers = {
    client_name = var.client_name
    environment = var.environment
  }
}

locals {
  storage_account_name = length(var.name) > 0 ? var.name : lower(format("st%s%s%s",
    substr(var.client_name, 0, min(8, length(var.client_name))),
    substr(var.environment, 0, min(4, length(var.environment))),
    random_string.storage_suffix.result
  ))

  name_length_check = length(local.storage_account_name) <= 24 ? local.storage_account_name : substr(local.storage_account_name, 0, 24)

  default_tags = {
    Environment   = var.environment
    Client        = var.client_name
    ManagedBy     = "Terraform"
    CreatedDate   = formatdate("YYYY-MM-DD", timestamp())
    Module        = "storage-account"
    ModuleVersion = "1.0.0"
  }

  environment_config = {
    dev = {
      backup_retention_days = 7
      security_level       = "Standard"
      enable_monitoring    = true
    }
    test = {
      backup_retention_days = 14
      security_level       = "Enhanced"
      enable_monitoring    = true
    }
    staging = {
      backup_retention_days = 30
      security_level       = "High"
      enable_monitoring    = true
    }
    prod = {
      backup_retention_days = 90
      security_level       = "Critical"
      enable_monitoring    = true
    }
  }

  current_env_config = local.environment_config[var.environment]
  
  merged_tags = merge(
    local.default_tags,
    {
      BackupRetention = "${local.current_env_config.backup_retention_days} days"
      SecurityLevel   = local.current_env_config.security_level
    },
    var.tags
  )

  customer_managed_key_enabled = var.customer_managed_key != null
  network_rules_enabled         = var.network_rules.default_action == "Deny" || length(var.network_rules.ip_rules) > 0 || length(var.network_rules.virtual_network_subnet_ids) > 0
}

resource "azurerm_storage_account" "main" {
  name                = local.name_length_check
  resource_group_name = var.resource_group_name
  location            = var.location

  account_kind             = var.account_kind
  account_tier             = var.account_tier
  account_replication_type = var.account_replication_type
  access_tier              = var.access_tier

  min_tls_version                   = var.min_tls_version
  https_traffic_only_enabled        = var.https_traffic_only_enabled
  public_network_access_enabled     = var.public_network_access_enabled
  allow_nested_items_to_be_public   = var.allow_nested_items_to_be_public
  shared_access_key_enabled         = var.shared_access_key_enabled
  default_to_oauth_authentication   = var.default_to_oauth_authentication

  cross_tenant_replication_enabled  = var.cross_tenant_replication_enabled
  infrastructure_encryption_enabled = var.infrastructure_encryption_enabled
  large_file_share_enabled          = var.large_file_share_enabled
  nfsv3_enabled                     = var.nfsv3_enabled
  is_hns_enabled                    = var.is_hns_enabled
  sftp_enabled                      = var.sftp_enabled
  edge_zone                         = var.edge_zone

  dynamic "identity" {
    for_each = var.managed_identities.system_assigned || length(var.managed_identities.user_assigned_resource_ids) > 0 ? [1] : []
    
    content {
      type = var.managed_identities.system_assigned && length(var.managed_identities.user_assigned_resource_ids) > 0 ? "SystemAssigned, UserAssigned" : var.managed_identities.system_assigned ? "SystemAssigned" : "UserAssigned"
      identity_ids = length(var.managed_identities.user_assigned_resource_ids) > 0 ? var.managed_identities.user_assigned_resource_ids : null
    }
  }

  dynamic "customer_managed_key" {
    for_each = local.customer_managed_key_enabled ? [1] : []
    
    content {
      key_vault_key_id          = var.customer_managed_key.key_vault_key_id
      user_assigned_identity_id = var.customer_managed_key.user_assigned_identity_id
    }
  }

  dynamic "network_rules" {
    for_each = local.network_rules_enabled ? [1] : []
    
    content {
      default_action             = var.network_rules.default_action
      ip_rules                   = var.network_rules.ip_rules
      virtual_network_subnet_ids = var.network_rules.virtual_network_subnet_ids
      bypass                     = var.network_rules.bypass
    }
  }

  dynamic "blob_properties" {
    for_each = var.blob_properties != null ? [var.blob_properties] : []
    
    content {
      versioning_enabled            = blob_properties.value.versioning_enabled
      change_feed_enabled           = blob_properties.value.change_feed_enabled
      change_feed_retention_in_days = blob_properties.value.change_feed_retention_in_days
      default_service_version       = blob_properties.value.default_service_version
      last_access_time_enabled      = blob_properties.value.last_access_time_enabled

      dynamic "cors_rule" {
        for_each = blob_properties.value.cors_rule != null ? blob_properties.value.cors_rule : []
        
        content {
          allowed_headers    = cors_rule.value.allowed_headers
          allowed_methods    = cors_rule.value.allowed_methods
          allowed_origins    = cors_rule.value.allowed_origins
          exposed_headers    = cors_rule.value.exposed_headers
          max_age_in_seconds = cors_rule.value.max_age_in_seconds
        }
      }

      dynamic "delete_retention_policy" {
        for_each = blob_properties.value.delete_retention_policy != null ? [blob_properties.value.delete_retention_policy] : []
        
        content {
          days                     = delete_retention_policy.value.days
          permanent_delete_enabled = delete_retention_policy.value.permanent_delete_enabled
        }
      }

      dynamic "container_delete_retention_policy" {
        for_each = blob_properties.value.container_delete_retention_policy != null ? [blob_properties.value.container_delete_retention_policy] : []
        
        content {
          days = container_delete_retention_policy.value.days
        }
      }
    }
  }

  tags = local.merged_tags

  lifecycle {
    ignore_changes = [
      tags["CreatedDate"]
    ]
    
    precondition {
      condition     = can(regex("^[a-z0-9]{3,24}$", local.name_length_check))
      error_message = "Storage account name must be between 3-24 characters, lowercase letters and numbers only."
    }
    
    precondition {
      condition     = !(var.account_tier == "Premium" && var.account_replication_type == "GRS")
      error_message = "Premium tier storage accounts do not support GRS replication."
    }
  }
}

resource "azurerm_storage_container" "containers" {
  for_each = {
    for container in var.containers : container.name => container
  }

  name                  = each.value.name
  storage_account_name  = azurerm_storage_account.main.name
  container_access_type = each.value.container_access_type
  metadata              = each.value.metadata

  depends_on = [azurerm_storage_account.main]
}

resource "azurerm_storage_share" "file_shares" {
  for_each = {
    for share in var.file_shares : share.name => share
  }

  name                 = each.value.name
  storage_account_name = azurerm_storage_account.main.name
  quota                = each.value.quota
  enabled_protocol     = each.value.enabled_protocol
  metadata             = each.value.metadata

  dynamic "acl" {
    for_each = each.value.acl != null ? each.value.acl : []
    
    content {
      id = acl.value.id
      
      access_policy {
        permissions = acl.value.permissions
        start       = acl.value.start
        expiry      = acl.value.expiry
      }
    }
  }

  depends_on = [azurerm_storage_account.main]
}

resource "azurerm_storage_queue" "queues" {
  for_each = {
    for queue in var.queues : queue.name => queue
  }

  name                 = each.value.name
  storage_account_name = azurerm_storage_account.main.name
  metadata             = each.value.metadata

  depends_on = [azurerm_storage_account.main]
}

resource "azurerm_storage_table" "tables" {
  for_each = {
    for table in var.tables : table.name => table
  }

  name                 = each.value.name
  storage_account_name = azurerm_storage_account.main.name

  dynamic "acl" {
    for_each = each.value.acl != null ? each.value.acl : []
    
    content {
      id = acl.value.id
      
      access_policy {
        permissions = acl.value.permissions
        start       = acl.value.start
        expiry      = acl.value.expiry
      }
    }
  }

  depends_on = [azurerm_storage_account.main]
}

resource "azurerm_private_endpoint" "private_endpoints" {
  for_each = var.private_endpoints

  name                = coalesce(each.value.private_service_connection_name, "${local.name_length_check}-${each.key}-pe")
  location            = coalesce(each.value.location, var.location)
  resource_group_name = coalesce(each.value.resource_group_name, var.resource_group_name)
  subnet_id           = each.value.subnet_resource_id

  private_service_connection {
    name                           = coalesce(each.value.private_service_connection_name, "${local.name_length_check}-${each.key}-psc")
    private_connection_resource_id = azurerm_storage_account.main.id
    subresource_names              = [each.value.subresource_name]
    is_manual_connection           = false
  }

  dynamic "private_dns_zone_group" {
    for_each = length(each.value.private_dns_zone_resource_ids) > 0 ? [1] : []
    
    content {
      name                 = each.value.private_dns_zone_group_name
      private_dns_zone_ids = each.value.private_dns_zone_resource_ids
    }
  }

  dynamic "ip_configuration" {
    for_each = each.value.ip_configurations
    
    content {
      name               = ip_configuration.value.name
      private_ip_address = ip_configuration.value.private_ip_address
      subresource_name   = each.value.subresource_name
    }
  }

  tags = local.merged_tags

  depends_on = [azurerm_storage_account.main]
}

resource "azurerm_role_assignment" "role_assignments" {
  for_each = var.role_assignments

  scope                            = azurerm_storage_account.main.id
  role_definition_id               = strcontains(lower(each.value.role_definition_id_or_name), lower("/subscriptions/")) ? each.value.role_definition_id_or_name : null
  role_definition_name             = strcontains(lower(each.value.role_definition_id_or_name), lower("/subscriptions/")) ? null : each.value.role_definition_id_or_name
  principal_id                     = each.value.principal_id
  condition                        = each.value.condition
  condition_version                = each.value.condition_version
  skip_service_principal_aad_check = each.value.skip_service_principal_aad_check
  description                      = each.value.description

  depends_on = [azurerm_storage_account.main]
}