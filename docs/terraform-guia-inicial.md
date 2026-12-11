# Terraform no laboratório de Azure

Terraform é uma ferramenta de infraestrutura como código (IaC). Em arquivos `.tf`, você descreve os recursos que quer ter. O Terraform calcula as mudanças necessárias e usa um *provider* para conversar com a plataforma. Neste projeto, o provider `azurerm` conecta o Terraform à Azure.

## O que o código provisiona

Em [main.tf](../terraform-iac/main.tf), cada bloco `resource` descreve um recurso gerenciado pelo Terraform.

| Recurso | Papel no laboratório |
| --- | --- |
| Resource group | Agrupa os recursos do laboratório na Azure. |
| ACR (Azure Container Registry) | Armazena as imagens de container do frontend e do backend. O código usa o nível Basic e desabilita a conta de administrador. |
| AKS (Azure Kubernetes Service) | Executa os containers em um cluster Kubernetes no nível Free com um nó. |
| Atribuição `AcrPull` | Permite que a identidade gerenciada do kubelet, o agente do nó do AKS, baixe imagens do ACR. |

O ACR e o AKS referenciam `azurerm_resource_group.lab.name`, então o Terraform sabe que precisa criar o grupo primeiro. A atribuição `AcrPull` referencia o ID do ACR e a identidade do kubelet, então depende dos dois. Essas referências determinam a ordem de criação.

Depois de criar a infraestrutura de DEV, o roteiro publica as imagens com Docker e instala a aplicação com `kubectl`, usando os manifestos de [k8s/](../k8s/). Os valores de saída do Terraform fornecem os nomes e o endereço do registro usados nessa etapa.

## Como ler os arquivos

| Arquivo | O que procurar |
| --- | --- |
| [versions.tf](../terraform-iac/versions.tf) | As versões compatíveis do Terraform e do provider AzureRM, e o backend `azurerm`, que guarda o estado em Azure Blob Storage. |
| [main.tf](../terraform-iac/main.tf) | Os recursos, suas referências e o bloco `locals`, que calcula valores reutilizados como o prefixo dos nomes e as tags. |
| [variables.tf](../terraform-iac/variables.tf) | As entradas e suas validações. Por exemplo, `environment` aceita `dev`, `qa` ou `prd`. |
| [outputs.tf](../terraform-iac/outputs.tf) | Os valores que o módulo expõe. O roteiro usa `terraform output -raw acr_login_server` para obter o endereço do ACR e montar as tags das imagens. |
| [.terraform.lock.hcl](../terraform-iac/.terraform.lock.hcl) | A versão selecionada do provider e seus checksums, usados para reproduzir e verificar a instalação. |

Em [dev.tfvars](../terraform-iac/dev.tfvars), `environment = "dev"` preenche `var.environment`. O `locals` usa esse valor para formar o prefixo `appdeploy-dev`, que vira `appdeploy-dev-rg` no resource group e `appdeploy-dev-aks` no cluster. Cada `.tfvars` também informa a região e o tamanho da VM do nó. O sufixo do nome do ACR vem da variável de ambiente `TF_VAR_acr_suffix`.

## Como DEV, QA e PRD usam o mesmo código

`terraform-iac/` é o módulo raiz, ou seja, o diretório com a configuração que o Terraform executa. O argumento `-var-file` seleciona os valores para essa execução. O `terraform init` recebe separadamente a conta de armazenamento, o container e a chave do estado.

| Ambiente | Entradas | Chave do estado | Fluxo do laboratório |
| --- | --- | --- | --- |
| DEV | [terraform-iac/dev.tfvars](../terraform-iac/dev.tfvars) | `dev.tfstate` | Plano no GitHub Actions. Plano com consulta à Azure e apply manuais na sandbox. |
| QA | [terraform-qa/qa.tfvars](../terraform-qa/qa.tfvars) | `qa.tfstate` | Plano no GitHub Actions. |
| PRD | [terraform-prd/prd.tfvars](../terraform-prd/prd.tfvars) | `prd.tfstate` | Plano no GitHub Actions. |

O **estado** é o registro que associa endereços no código, como `azurerm_resource_group.lab`, aos recursos reais na Azure. Cada ambiente usa seu próprio container e sua própria chave de estado. Por isso, ao montar um plano, confira tanto o `.tfvars` quanto o destino do backend em `init`.

No GitHub Actions, o fluxo valida o código no PR para `release`. PRs do próprio repositório também geram um plano de prévia com valores de DEV e estado isolado em `dev-pr-plan.tfstate`. Depois do merge, o workflow publica um pacote com os `.tf` e o lockfile. Cada ambiente usa o mesmo pacote verificado por checksum, lê o `.tfvars` do mesmo commit e gera seu próprio plano.

## Do código às mudanças

1. `terraform init` instala o provider e, nas execuções na Azure, inicializa o backend remoto.
2. `terraform validate` verifica a estrutura e a consistência da configuração. `terraform test` executa os cenários de teste escritos no projeto.
3. `terraform plan` mostra as mudanças propostas. Na saída, `+` indica criação, `~` indica alteração no lugar, `-` indica remoção e `-/+` indica substituição. No laboratório, os planos do GitHub usam o estado gravado. O plano manual de DEV consulta a Azure para atualizar a visão dos recursos.
4. `terraform apply` executa as mudanças. No roteiro de DEV, você revisa um plano salvo e aplica esse mesmo arquivo.

## Primeiro exercício local

Com o Terraform 1.14.3, a mesma versão usada no GitHub Actions, execute na raiz do repositório.

```powershell
terraform -chdir=terraform-iac init -backend=false -lockfile=readonly
terraform -chdir=terraform-iac validate
terraform -chdir=terraform-iac test
```

O `init` instala o provider sem inicializar o backend remoto. Os cenários de [lab.tftest.hcl](../terraform-iac/tests/lab.tftest.hcl) usam um provider simulado e executam apenas planos. Leia o teste `reject_invalid_inputs` junto com `variables.tf` e tente identificar quais validações devem falhar para `production`, uma região em branco e `INVALID-SUFFIX`. O outro teste verifica o modo de permissões do ACR e se a conta de administrador está desabilitada.

Quando quiser seguir o ciclo completo na sandbox, use o [roteiro de publicação, apply e limpeza do laboratório](../README.md#2-gere-e-promova-um-pacote-de-iac).
