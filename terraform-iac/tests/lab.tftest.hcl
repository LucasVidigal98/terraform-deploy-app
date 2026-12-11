mock_provider "azurerm" {}

variables {
  environment  = "dev"
  location     = "eastus2"
  node_vm_size = "Standard_D4s_v5"
  acr_suffix   = "test123"
}

run "registry_uses_rbac_without_admin_credentials" {
  command = plan

  # AKS computed nested blocks require its real provider planning logic.
  plan_options {
    target = [azurerm_container_registry.lab]
  }

  assert {
    condition = (
      azurerm_container_registry.lab.role_assignment_mode == "LegacyRegistryPermissions" &&
      !azurerm_container_registry.lab.admin_enabled
    )
    error_message = "O registry deve usar permissoes RBAC compativeis com AcrPull e manter o admin desabilitado."
  }
}

run "reject_invalid_inputs" {
  command = plan

  plan_options {
    target = [azurerm_container_registry.lab]
  }

  variables {
    environment = "production"
    location    = " "
    acr_suffix  = "INVALID-SUFFIX"
  }

  expect_failures = [var.environment, var.location, var.acr_suffix]
}
