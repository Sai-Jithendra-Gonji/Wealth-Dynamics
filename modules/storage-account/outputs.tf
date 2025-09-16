output "id" {
  description = "The ID of the Storage Account."
  value       = azurerm_storage_account.main.id
}

output "name" {
  description = "The name of the Storage Account."
  value       = azurerm_storage_account.main.name
}

output "location" {
  description = "The Azure region of the Storage Account."
  value       = azurerm_storage_account.main.location
}

output "resource_group_name" {
  description = "The resource group name of the Storage Account."
  value       = azurerm_storage_account.main.resource_group_name
}

output "primary_blob_endpoint" {
  description = "The endpoint URL for blob storage in the primary location."
  value       = azurerm_storage_account.main.primary_blob_endpoint
}

output "primary_connection_string" {
  description = "The connection string associated with the primary location."
  value       = azurerm_storage_account.main.primary_connection_string
  sensitive   = true
}

output "primary_access_key" {
  description = "The primary access key for the Storage Account."
  value       = azurerm_storage_account.main.primary_access_key
  sensitive   = true
}

output "principal_id" {
  description = "The Principal ID associated with the Managed Service Identity of the Storage Account."
  value       = length(azurerm_storage_account.main.identity) > 0 ? azurerm_storage_account.main.identity[0].principal_id : null
}

output "containers" {
  description = "Map of created blob containers."
  value = {
    for k, v in azurerm_storage_container.containers : k => {
      id   = v.id
      name = v.name
    }
  }
}

output "file_shares" {
  description = "Map of created file shares."
  value = {
    for k, v in azurerm_storage_share.file_shares : k => {
      id   = v.id
      name = v.name
      url  = v.url
    }
  }
}

output "client_name" {
  description = "The client name for resource identification."
  value       = var.client_name
}

output "environment" {
  description = "The environment name for resource identification."
  value       = var.environment
}

output "tags" {
  description = "The tags assigned to the Storage Account."
  value       = azurerm_storage_account.main.tags
}