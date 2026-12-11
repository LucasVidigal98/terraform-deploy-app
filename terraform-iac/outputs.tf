output "resource_group_name" {
  description = "Resource group usado pelos comandos de deploy."
  value       = azurerm_resource_group.lab.name
}

output "aks_name" {
  description = "Nome do cluster para az aks get-credentials."
  value       = azurerm_kubernetes_cluster.lab.name
}

output "acr_name" {
  description = "Nome do registry para az acr login."
  value       = azurerm_container_registry.lab.name
}

output "acr_login_server" {
  description = "Hostname do registry usado nas tags das imagens."
  value       = azurerm_container_registry.lab.login_server
}

output "acr_id" {
  description = "ID do registry para configurar permissoes de push na identidade do CI."
  value       = azurerm_container_registry.lab.id
}

output "kubelet_identity_object_id" {
  description = "Object ID da identidade do kubelet autorizada com AcrPull."
  value       = azurerm_kubernetes_cluster.lab.kubelet_identity[0].object_id
}
