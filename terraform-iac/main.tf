locals {
  name_prefix = "appdeploy-${var.environment}"
  tags = {
    project     = "terraform-app-deploy"
    environment = var.environment
    managed_by  = "terraform"
  }
}

resource "azurerm_resource_group" "lab" {
  name     = "${local.name_prefix}-rg"
  location = var.location
  tags     = local.tags
}

resource "azurerm_container_registry" "lab" {
  name                 = "appdeploy${var.environment}${var.acr_suffix}"
  resource_group_name  = azurerm_resource_group.lab.name
  location             = azurerm_resource_group.lab.location
  sku                  = "Basic"
  admin_enabled        = false
  role_assignment_mode = "LegacyRegistryPermissions"
  tags                 = local.tags
}

resource "azurerm_kubernetes_cluster" "lab" {
  name                = "${local.name_prefix}-aks"
  resource_group_name = azurerm_resource_group.lab.name
  location            = azurerm_resource_group.lab.location
  dns_prefix          = local.name_prefix
  sku_tier            = "Free"

  # shortcut: um no nao oferece alta disponibilidade; ampliar o pool antes de uso real.
  default_node_pool {
    name            = "system"
    vm_size         = var.node_vm_size
    node_count      = 1
    os_disk_size_gb = 64
    os_sku          = "Ubuntu"
  }

  identity {
    type = "SystemAssigned"
  }

  network_profile {
    network_plugin      = "azure"
    network_plugin_mode = "overlay"
    load_balancer_sku   = "standard"
  }

  role_based_access_control_enabled = true
  tags                              = local.tags
}

resource "azurerm_role_assignment" "acr_pull" {
  scope                            = azurerm_container_registry.lab.id
  role_definition_name             = "AcrPull"
  principal_id                     = azurerm_kubernetes_cluster.lab.kubelet_identity[0].object_id
  skip_service_principal_aad_check = true
}
