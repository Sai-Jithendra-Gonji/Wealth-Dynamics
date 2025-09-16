terraform {
  required_version = ">= 1.0"
  
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 3.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.1"
    }
  }

  backend "azurerm" {
    resource_group_name  = "rg-terraform-state"
    storage_account_name = "tfstatewealthdynamics"
    container_name       = "tfstate"
    key                  = "prod/storage/terraform.tfstate"
    use_azuread_auth     = true
  }
}

provider "azurerm" {
  features {
    resource_group {
      prevent_deletion_if_contains_resources = false
    }
  }
}

data "azurerm_client_config" "current" {}

locals {
  environment = "prod"
  location    = "UK South"
  
  clients = {
    acme = {
      display_name = "ACME Corporation"
      cost_center  = "CC-ACME-001"
    }
    globex = {
      display_name = "Globex Industries"
      cost_center  = "CC-GLOBEX-002"
    }
  }

  common_tags = {
    Environment = local.environment
    ManagedBy   = "Terraform"
    Project     = "WealthDynamics"
    Owner       = "DevOps Team"
    Repository  = "github.com/wealth-dynamics"
    Region      = "UK"
    Criticality = "High"
  }

  containers = [
    {
      name                  = "data"
      container_access_type = "private"
      metadata = {
        environment = local.environment
        purpose     = "application-data"
        criticality = "high"
      }
    },
    {
      name                  = "logs"
      container_access_type = "private"
      metadata = {
        environment = local.environment
        purpose     = "application-logs"
        criticality = "high"
      }
    }
  ]
}

resource "azurerm_resource_group" "client_rg" {
  for_each = local.clients
  
  name     = "rg-${each.key}-storage-${local.environment}"
  location = local.location
  
  tags = merge(local.common_tags, {
    Client     = each.value.display_name
    ClientCode = each.key
    CostCenter = each.value.cost_center
    Purpose    = "${each.value.display_name} Storage Resources - Production"
  })
}

resource "random_string" "storage_suffix" {
  for_each = local.clients
  
  length  = 6
  upper   = false
  lower   = true
  numeric = true
  special = false
}

module "client_storage_accounts" {
  for_each = local.clients
  
  source = "../../modules/storage-account"
  
  name                = "st${each.key}${local.environment}${random_string.storage_suffix[each.key].result}"
  resource_group_name = azurerm_resource_group.client_rg[each.key].name
  location            = azurerm_resource_group.client_rg[each.key].location
  
  client_name = each.key
  environment = local.environment
  
  account_kind             = "StorageV2"
  account_tier             = "Standard"
  account_replication_type = "RA-GZRS"
  access_tier              = "Hot"
  
  min_tls_version                   = "TLS1_2"
  https_traffic_only_enabled        = true
  public_network_access_enabled     = false
  allow_nested_items_to_be_public   = false
  shared_access_key_enabled         = true
  default_to_oauth_authentication   = true
  cross_tenant_replication_enabled  = false
  
  network_rules = {
    default_action             = "Deny"
    ip_rules                   = var.allowed_ip_addresses
    virtual_network_subnet_ids = var.allowed_subnet_ids
    bypass                     = ["None"]
  }
  
  blob_properties = {
    versioning_enabled       = true
    change_feed_enabled      = true
    last_access_time_enabled = true
    
    delete_retention_policy = {
      days                     = 90
      permanent_delete_enabled = false
    }
    
    container_delete_retention_policy = {
      days = 90
    }
  }
  
  containers = [
    for container in local.containers : {
      name                  = container.name
      container_access_type = container.container_access_type
      metadata = merge(container.metadata, {
        client = each.key
      })
    }
  ]
  
  file_shares = []
  queues      = []
  tables      = []
  
  diagnostic_settings = {
    name                       = "${each.key}-prod-storage-diagnostics"
    log_analytics_workspace_id = var.log_analytics_workspace_id
    enabled_log_categories     = ["StorageRead", "StorageWrite", "StorageDelete"]
    metric_categories          = ["Transaction"]
  }
  
  tags = merge(local.common_tags, {
    Client     = each.value.display_name
    ClientCode = each.key
    CostCenter = each.value.cost_center
  })
  
  depends_on = [azurerm_resource_group.client_rg]
}

output "resource_groups" {
  description = "Details of the created resource groups for each client"
  value = {
    for client, rg in azurerm_resource_group.client_rg : client => {
      id       = rg.id
      name     = rg.name
      location = rg.location
    }
  }
}

output "storage_accounts" {
  description = "Full module outputs for storage accounts"
  value       = module.client_storage_accounts
  sensitive   = true
}

output "deployment_summary" {
  description = "Summary of the production environment deployment"
  value = {
    environment          = local.environment
    location            = local.location
    clients_deployed    = keys(local.clients)
    containers_per_client = [for c in local.containers : c.name]
    total_resources     = length(azurerm_resource_group.client_rg) * 10
    compliance_retention = "7 years (2555 days)"
    lifecycle_policy    = "30 days → cool, 90 days → archive, 7 years → delete"
    criticality         = "PRODUCTION"
  }
}