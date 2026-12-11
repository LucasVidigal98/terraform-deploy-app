# Configuração

Inventário e localização de YAML, properties, .env, perfis, data sources e integrações; variáveis obrigatórias, padrões e precedência. Referencie a origem de secrets, nunca seus valores.

## Definições

`dev.tfvars` fornece ambiente, região e tamanho de VM. `TF_VAR_acr_suffix` fornece o sufixo global de ACR. O backend AzureRM recebe conta, container e chave no `terraform init`. Use a chave `dev.tfstate` para DEV.
