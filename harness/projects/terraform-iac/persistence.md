# Persistência

Armazenamento SQL, NoSQL, arquivos ou outras soluções; acesso, repositórios, mapeamentos, transações e migrations (ferramenta, nomes, versões e controle de execução).

## Definições

Cada ambiente tem container e chave separados no backend AzureRM. O PR usa um estado vazio de recursos, isolado de DEV. O bootstrap do estado é feito fora do resource group gerenciado pelo Terraform.
