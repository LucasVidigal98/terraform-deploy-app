# Arquitetura

Organização, camadas, responsabilidades, limites e direção das dependências adotadas.

## Definições

O módulo raiz provisiona resource group, ACR Basic e AKS Free com um nó. A atribuição `AcrPull` é criada no ACR para a identidade gerenciada do kubelet. O GitHub Actions empacota a configuração e o lockfile após o merge para `release`.
