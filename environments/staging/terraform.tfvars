# Optional: Log Analytics Workspace ID for diagnostic settings
# log_analytics_workspace_id = "/subscriptions/xxxx-xxxx-xxxx-xxxx/resourceGroups/rg-monitoring/providers/Microsoft.OperationalInsights/workspaces/law-wealth-dynamics-staging"

# Allowed IP addresses for storage account access in staging environment
allowed_ip_addresses = [
  # "203.0.113.0/24",      # Example: Office network
  # "198.51.100.10/32",    # Example: VPN gateway
]

# Allowed subnet IDs for storage account access
allowed_subnet_ids = [
  # "/subscriptions/xxxx/resourceGroups/rg-network/providers/Microsoft.Network/virtualNetworks/vnet-staging/subnets/subnet-apps",
]