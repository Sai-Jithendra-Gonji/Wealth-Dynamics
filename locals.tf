locals {
  naming = {
    storage_prefix = "st"
    rg_prefix     = "rg"
    separator     = "-"
    max_length = {
      storage = 24
      rg      = 90
    }
  }

  common_tags = {
    Project    = "WealthDynamics"
    ManagedBy  = "Terraform"
    Owner      = "DevOps Team"
    Repository = "github.com/wealth-dynamics"
  }

  clients = {
    "acme" = {
      display_name    = "ACME Corporation"
      business_unit   = "Manufacturing"
      cost_center     = "CC-ACME-001"
      data_residency  = "US"
      compliance_tier = "standard"
      contact_email   = "devops@acme.com"
      
      storage_requirements = {
        encryption_required = false
        backup_required     = true
        audit_required      = true
      }
      
      tags = {
        ClientCode   = "ACME"
        BusinessUnit = "Manufacturing"
        CostCenter   = "CC-ACME-001"
        DataClass    = "business"
      }
    }
    
    "globex" = {
      display_name    = "Globex Industries"
      business_unit   = "Financial Services"
      cost_center     = "CC-GLOBEX-002"
      data_residency  = "US"
      compliance_tier = "high"
      contact_email   = "it@globex.com"
      
      storage_requirements = {
        encryption_required = true
        backup_required     = true
        audit_required      = true
      }
      
      tags = {
        ClientCode   = "GLOBEX"
        BusinessUnit = "Financial Services"
        CostCenter   = "CC-GLOBEX-002"
        DataClass    = "financial"
        Compliance   = "SOX"
      }
    }
    
    "initech" = {
      display_name    = "Initech Systems"
      business_unit   = "Technology"
      cost_center     = "CC-INITECH-003"
      data_residency  = "US"
      compliance_tier = "standard"
      contact_email   = "admin@initech.com"
      
      storage_requirements = {
        encryption_required = false
        backup_required     = true
        audit_required      = false
      }
      
      tags = {
        ClientCode   = "INITECH"
        BusinessUnit = "Technology"
        CostCenter   = "CC-INITECH-003"
        DataClass    = "general"
      }
    }
    
    "wayneent" = {
      display_name    = "Wayne Enterprises"
      business_unit   = "Conglomerate"
      cost_center     = "CC-WAYNE-004"
      data_residency  = "US"
      compliance_tier = "high"
      contact_email   = "it@wayneenterprises.com"
      
      storage_requirements = {
        encryption_required = true
        backup_required     = true
        audit_required      = true
      }
      
      tags = {
        ClientCode   = "WAYNE"
        BusinessUnit = "Conglomerate"
        CostCenter   = "CC-WAYNE-004"
        DataClass    = "enterprise"
        Compliance   = "SOC2"
      }
    }
  }

  environments = {
    dev = {
      location = "East US"
      
      storage = {
        tier             = "Standard"
        replication_type = "LRS"
        access_tier      = "Hot"
        
        network_rules = {
          default_action = "Allow"
          bypass         = ["AzureServices"]
        }
        
        retention = {
          days = 7
        }
        
        security = {
          public_access = true
          min_tls       = "TLS1_2"
        }
        
        features = {
          versioning_enabled       = false
          change_feed_enabled      = false
          last_access_time_enabled = false
        }
      }
    }
    
    test = {
      location = "East US"
      
      storage = {
        tier             = "Standard"
        replication_type = "ZRS"
        access_tier      = "Hot"
        
        network_rules = {
          default_action = "Deny"
          bypass         = ["AzureServices"]
        }
        
        retention = {
          days = 14
        }
        
        security = {
          public_access = false
          min_tls       = "TLS1_2"
        }
        
        features = {
          versioning_enabled       = true
          change_feed_enabled      = false
          last_access_time_enabled = false
        }
      }
    }
    
    staging = {
      location = "East US"
      
      storage = {
        tier             = "Standard"
        replication_type = "GRS"
        access_tier      = "Hot"
        
        network_rules = {
          default_action = "Deny"
          bypass         = ["AzureServices"]
        }
        
        retention = {
          days = 30
        }
        
        security = {
          public_access = false
          min_tls       = "TLS1_2"
        }
        
        features = {
          versioning_enabled       = true
          change_feed_enabled      = true
          last_access_time_enabled = true
        }
      }
    }
    
    prod = {
      location = "East US"
      
      storage = {
        tier             = "Standard"
        replication_type = "RA-GZRS"
        access_tier      = "Hot"
        
        network_rules = {
          default_action = "Deny"
          bypass         = ["None"]
        }
        
        retention = {
          days = 90
        }
        
        security = {
          public_access = false
          min_tls       = "TLS1_2"
          cmk_enabled   = true
        }
        
        features = {
          versioning_enabled       = true
          change_feed_enabled      = true
          last_access_time_enabled = true
        }
      }
    }
  }

  security = {
    network_default_action = "Deny"
    allowed_ip_ranges      = []
    allowed_subnet_ids     = []
    min_tls_version        = "TLS1_2"
  }

  monitoring = {
    metrics_retention_days = 30
    logs_retention_days    = 30
  }
}