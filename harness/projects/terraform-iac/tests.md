# Testes unitários

Ferramentas, organização, execução, mocks/fakes/stubs e cobertura. Testes unitários devem verificar comportamentos sem banco, rede ou infraestrutura externa. Metas de cobertura somente quando definidas.

## Definições

Use `terraform init -backend=false -lockfile=readonly`, `terraform validate` e `terraform test` em `terraform-iac/`. Os testes simulam AzureRM e cobrem as validações de entrada e o modo do ACR compatível com `AcrPull`. Os planos com o backend AzureRM fazem parte do exercício na sandbox.
