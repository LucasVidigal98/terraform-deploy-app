# Configuração

Inventário e localização de YAML, properties, .env, perfis, data sources e integrações; variáveis obrigatórias, padrões e precedência. Referencie a origem de secrets, nunca seus valores.

## Definições

O GitHub Environment `prd` aponta para o container privado de estado de PRD. A chave do blob é `prd.tfstate` e os valores de infraestrutura ficam em `terraform-prd/prd.tfvars`.
