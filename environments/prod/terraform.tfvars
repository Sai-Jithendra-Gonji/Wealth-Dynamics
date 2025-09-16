# Optional: Log Analytics Workspace ID for diagnostic settings
# log_analytics_workspace_id = "/subscriptions/xxxx-xxxx-xxxx-xxxx/resourceGroups/rg-monitoring/providers/Microsoft.OperationalInsights/workspaces/law-wealth-dynamics-prod"

# Allowed IP addresses for storage account access in production environment
# Production may have more restricted access
allowed_ip_addresses = [
  # "203.0.113.0/24",      # Example: Corporate network only
  # "198.51.100.10/32",    # Example: Secured VPN gateway
]

# Allowed subnet IDs for storage account access
# Production should use private endpoints where possible
allowed_subnet_ids = [
  # "/subscriptions/xxxx/resourceGroups/rg-network/providers/Microsoft.Network/virtualNetworks/vnet-prod/subnets/subnet-secure",
]