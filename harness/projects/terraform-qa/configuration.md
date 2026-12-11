# Configuração

Inventário e localização de YAML, properties, .env, perfis, data sources e integrações; variáveis obrigatórias, padrões e precedência. Referencie a origem de secrets, nunca seus valores.

## Definições

O GitHub Environment `qa` aponta para o container privado de estado de QA. A chave do blob é `qa.tfstate` e os valores de infraestrutura ficam em `terraform-qa/qa.tfvars`.
