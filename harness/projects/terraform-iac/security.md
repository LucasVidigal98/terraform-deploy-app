# Segurança

Autenticação, autorização, API keys e mecanismos de acesso adotados. Referencie credenciais sem registrar valores. Escolhas futuras podem permanecer pendentes.

## Definições

O ACR usa RBAC Registry Permissions, sem conta de administrador, com `AcrPull` para o kubelet. O GitHub Actions usa identidades OIDC com acesso de plano. O operador de DEV usa Azure CLI para revisar e aplicar na sandbox.
