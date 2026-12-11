# Laboratório de Azure, AKS e Terraform

Um monorepo que simula cinco repositórios. O Angular chama `/api/hello` na mesma origem e o NGINX encaminha a chamada para o Spring Boot. Na Azure, o NGINX usa o Service interno do backend. O acesso ao front no lab é por `port-forward`.

Para aprender Terraform com o código deste projeto, comece pelo [guia inicial do laboratório](docs/terraform-guia-inicial.md).

| Diretório | Responsabilidade |
| --- | --- |
| `frontend/` | Angular, NGINX e imagem do front |
| `backend/` | Java 21, Spring Boot e imagem da API |
| `terraform-iac/` | AKS, ACR, permissão de pull do kubelet e `dev.tfvars` |
| `terraform-qa/` | `qa.tfvars` |
| `terraform-prd/` | `prd.tfvars` |
| `k8s/` | Deployments e Services compartilhados pelo lab |

## 1. Rode localmente

Rode os comandos na raiz com o Docker Desktop em modo de containers Linux.

```powershell
docker compose up --build -d
docker compose logs -f backend
```

Quando o Spring Boot concluir a inicialização, saia dos logs com Ctrl+C. Abra [http://localhost:8080](http://localhost:8080) e confira a mensagem do Spring Boot na tela. Os dois comandos devem mostrar HTTP 200.

```powershell
curl.exe -fsS -i http://localhost:8080/api/hello
curl.exe -fsS -i http://localhost:8080/api/actuator/health
```

O backend está disponível aos outros containers como `backend:8080`. Para encerrar o ambiente local, rode `docker compose down`.

## 2. Gere e promova um pacote de IaC

Os workflows usam GitHub Actions. Coloque-os na branch padrão do repositório e na `release`, habilite proteção por PR na `release` e faça o primeiro PR de teste a partir de uma branch do próprio repositório.

1. **Validar IaC** roda formatação, validação e testes com AzureRM simulado no PR para `release`. Em PRs do próprio repositório, o job `dev-plan` usa os valores de DEV com estado isolado de prévia.
2. **Publicar pacote IaC** confere que o commit que chegou à `release` veio de um PR mesclado. Publica `iac-<SHA>` com um `tar.gz` contendo os arquivos `.tf` e o lockfile. O arquivo `SHA256SUMS` acompanha o pacote.
3. Em **Planejar pacote IaC por ambiente**, selecione a branch `release` e rode para `dev`, `qa` e `prd`, na ordem. Reutilize o mesmo `package_sha` e `release_run_id` do passo anterior. Cada execução verifica a origem e o checksum, extrai o pacote e faz um plano novo com os `tfvars` do ambiente selecionado, lidos do mesmo commit no monorepo.
4. Guarde os resumos das três execuções. Compare o SHA do commit e o SHA-256 do arquivo. Confira os `tfvars`, a revisão deles e as chaves `dev.tfstate`, `qa.tfstate` e `prd.tfstate`. Faça apply e deploy apenas em DEV.

### Prepare o Azure para os planos

Use uma sandbox autorizada. Confira a disponibilidade e a cota da VM escolhida nos `tfvars`. Estime o custo de nós, discos, rede, ACR e armazenamento de estado. O nível Free do AKS cobre o plano de controle. Um alerta de orçamento avisa sobre gastos. [Preços do AKS](https://learn.microsoft.com/azure/aks/free-standard-pricing-tiers) · [Alertas de orçamento](https://learn.microsoft.com/en-us/azure/cost-management/tutorial-acm-create-budgets)

- Tenha uma conta de armazenamento Azure fora do resource group que o lab vai destruir. Use containers privados distintos para `dev-pr-plan`, `dev`, `qa` e `prd`. Inicialize as quatro chaves com acesso de escrita antes de rodar os planos do GitHub. O estado de prévia fica vazio de recursos.
- Peça ao administrador para registrar `Microsoft.ContainerService`, `Microsoft.ContainerRegistry`, `Microsoft.Compute`, `Microsoft.Network`, `Microsoft.ManagedIdentity` e `Microsoft.Storage` na assinatura da sandbox. O provider AzureRM do lab usa os registros existentes.
- Configure os GitHub Environments `dev-pr-plan`, `dev`, `qa` e `prd`. Limite `dev`, `qa` e `prd` à branch `release`. Exija revisão em `dev-pr-plan` antes de conceder acesso ao Azure a código de PR. Use os workflows com código e colaboradores de confiança.
- Configure no Microsoft Entra ID uma identidade de plano por ambiente com federação OIDC. Use o subject `repo:ORGANIZACAO/REPOSITORIO:environment:NOME_DO_AMBIENTE` e a audience `api://AzureADTokenExchange`. Dê `Reader` na sandbox e `Storage Blob Data Reader` no container de estado do ambiente. O GitHub planeja com o estado gravado usando `-lock=false -refresh=false` para evitar leases e acesso às credenciais do AKS durante o refresh. Rode esses planos fora da janela de um apply. O plano manual de DEV atualiza a visão dos recursos antes de aplicar. [OIDC no Azure](https://docs.github.com/en/actions/how-tos/secure-your-work/security-harden-deployments/oidc-in-azure) · [Backend AzureRM](https://developer.hashicorp.com/terraform/language/backend/azurerm)
- No respectivo GitHub Environment, defina as variáveis abaixo. Use o mesmo sufixo nos quatro ambientes, com 6 a 12 letras minúsculas ou dígitos, e confira se o nome resultante do ACR está disponível globalmente.

| Variável | Valor |
| --- | --- |
| `AZURE_CLIENT_ID` | ID da aplicação ou da identidade federada |
| `AZURE_TENANT_ID` | ID do tenant do Microsoft Entra |
| `AZURE_SUBSCRIPTION_ID` | ID da assinatura Azure usada pelo ambiente |
| `TF_STATE_ACCOUNT` | Nome da conta de armazenamento de estado |
| `TF_STATE_CONTAINER` | Container privado de estado do ambiente |
| `TF_ACR_SUFFIX` | Sufixo do nome do registro |

Para inicializar os estados uma vez, abra um terminal separado com Terraform 1.14.3. Faça login na sandbox com Azure CLI como usuário com `Storage Blob Data Contributor` nos containers. Selecione a assinatura do laboratório e rode os comandos na raiz.

```powershell
$env:ARM_USE_CLI = 'true'
$env:ARM_USE_OIDC = 'false'
$env:ARM_USE_AZUREAD = 'true'
$env:TF_DATA_DIR = Join-Path (Get-Location).Path '.lab/bootstrap'
$stateAccount = '<nome-da-conta-de-estado>'
$containers = @{
    'dev-pr-plan' = '<container-previa>'
    dev = '<container-dev>'
    qa = '<container-qa>'
    prd = '<container-prd>'
}
foreach ($target in @('dev-pr-plan', 'dev', 'qa', 'prd')) {
    terraform -chdir=terraform-iac init -reconfigure -lockfile=readonly `
        "-backend-config=storage_account_name=$stateAccount" `
        "-backend-config=container_name=$($containers[$target])" `
        "-backend-config=key=$target.tfstate"
    if ($LASTEXITCODE -ne 0) { throw "Falha ao inicializar o estado de $target." }
    terraform -chdir=terraform-iac state pull | Out-Null
    if ($LASTEXITCODE -ne 0) { throw "Falha ao acessar o estado de $target." }
    $exists = az storage blob exists --account-name $stateAccount --container-name $containers[$target] `
        --name "$target.tfstate" --auth-mode login --query exists -o tsv
    if ($LASTEXITCODE -ne 0 -or $exists -ne 'true') { throw "Blob de estado de $target indisponível." }
}
```

Feche o terminal de inicialização antes de seguir para o apply de DEV.

## 3. Aplique o pacote de DEV

Use Terraform 1.14.3, Azure CLI, Docker, kubectl e GitHub CLI. Execute os comandos no PowerShell a partir da raiz, com o commit da publicação disponível no Git local. Selecione a assinatura da sandbox. Seu usuário Azure precisa poder criar os recursos e a atribuição `AcrPull`, publicar imagens no ACR, acessar o AKS e gravar no container de estado de DEV.

```powershell
az login
az account set --subscription '<id-da-assinatura-da-sandbox>'
$env:ARM_SUBSCRIPTION_ID = az account show --query id -o tsv
$env:ARM_USE_CLI = 'true'
$env:ARM_USE_OIDC = 'false'
$env:ARM_USE_AZUREAD = 'true'
$env:TF_VAR_acr_suffix = '<mesmo-sufixo-de-DEV>'

$sha = '<SHA-completo-do-pacote>'
$releaseRun = '<ID-da-execucao-de-publicacao>'
gh run download $releaseRun --name "iac-$sha" --dir ".lab/$sha"
if ($LASTEXITCODE -ne 0) { throw 'Falha ao baixar o artefato da execução indicada.' }

$packageFile = ".lab/$sha/iac-$sha.tar.gz"
$expectedHash = ((Get-Content ".lab/$sha/SHA256SUMS" -TotalCount 1) -split '\s+')[0]
if ((Get-FileHash $packageFile -Algorithm SHA256).Hash -ne $expectedHash) {
    throw 'O checksum do pacote não confere.'
}
New-Item -ItemType Directory -Force ".lab/$sha/iac" | Out-Null
tar.exe -xzf $packageFile --strip-components=1 -C ".lab/$sha/iac"
if ($LASTEXITCODE -ne 0) { throw 'Falha ao extrair o pacote.' }
git archive --format=zip --output=".lab/$sha/dev-tfvars.zip" $sha terraform-iac/dev.tfvars
if ($LASTEXITCODE -ne 0) { throw 'Falha ao extrair o arquivo de variáveis do commit.' }
tar.exe -xf ".lab/$sha/dev-tfvars.zip" -C ".lab/$sha"
if ($LASTEXITCODE -ne 0) { throw 'Falha ao abrir o arquivo de variáveis de DEV.' }

$devConfig = (Resolve-Path ".lab/$sha/terraform-iac/dev.tfvars").Path
$iac = (Resolve-Path ".lab/$sha/iac").Path
$stateAccount = '<TF_STATE_ACCOUNT de DEV>'
$stateContainer = '<TF_STATE_CONTAINER de DEV>'
terraform "-chdir=$iac" init -reconfigure -lockfile=readonly `
    "-backend-config=storage_account_name=$stateAccount" `
    "-backend-config=container_name=$stateContainer" `
    "-backend-config=key=dev.tfstate"
if ($LASTEXITCODE -ne 0) { throw 'Falha ao inicializar o backend de DEV.' }
$devPlan = "dev-$(Get-Date -Format yyyyMMdd-HHmmssfff).tfplan"
terraform "-chdir=$iac" plan "-var-file=$devConfig" "-out=$devPlan"
if ($LASTEXITCODE -ne 0) { throw 'Falha ao gerar o plano de DEV.' }
```

Revise o plano, confirme assinatura, região, nome e tamanho dos recursos, e aplique o plano salvo somente após a revisão.

```powershell
terraform "-chdir=$iac" apply $devPlan
if ($LASTEXITCODE -ne 0) { throw 'Falha ao aplicar a infraestrutura de DEV.' }
```

## 4. Publique as imagens e valide no AKS

```powershell
$rg = terraform "-chdir=$iac" output -raw resource_group_name
$aks = terraform "-chdir=$iac" output -raw aks_name
$acr = terraform "-chdir=$iac" output -raw acr_name
$registry = terraform "-chdir=$iac" output -raw acr_login_server

az acr login --name $acr
docker build --platform linux/amd64 -t "$registry/lab-backend:v1" ./backend
docker build --platform linux/amd64 -t "$registry/lab-frontend:v1" ./frontend
docker push "$registry/lab-backend:v1"
docker push "$registry/lab-frontend:v1"

$env:KUBECONFIG = Join-Path (Resolve-Path .lab).Path 'dev.kubeconfig'
az aks get-credentials --resource-group $rg --name $aks --file $env:KUBECONFIG --overwrite-existing
kubectl config current-context

$manifest = kubectl kustomize k8s | Out-String
$manifest = $manifest.Replace('image: lab-backend:v1', "image: $registry/lab-backend:v1")
$manifest.Replace('image: lab-frontend:v1', "image: $registry/lab-frontend:v1") | kubectl apply -f -
kubectl -n aks-lab rollout status deployment/backend --timeout=180s
kubectl -n aks-lab rollout status deployment/frontend --timeout=180s
kubectl -n aks-lab port-forward service/frontend 8080:8080
```

Abra o endereço local pelo navegador e registre a mensagem real do Spring Boot. Em outro terminal, guarde também a saída de `curl.exe -fsS -i http://localhost:8080/api/hello` como evidência do HTTP 200 vindo do AKS. Encerre o Compose antes do port-forward para liberar a porta 8080.

Encerre o `port-forward` com Ctrl+C e faça o exercício de diagnóstico no mesmo terminal.

```powershell
kubectl -n aks-lab set image deployment/backend "backend=$registry/lab-backend:tag-inexistente"
kubectl -n aks-lab get pods -l app=backend
kubectl -n aks-lab describe pod '<pod-da-nova-revisao>'
kubectl -n aks-lab rollout undo deployment/backend
kubectl -n aks-lab rollout status deployment/backend --timeout=180s
```

Observe os eventos de falha de pull do novo pod. Caso a imagem válida também falhe, confira o login server, as tags publicadas e a permissão `AcrPull` da identidade do kubelet. [Integração AKS e ACR](https://learn.microsoft.com/en-us/azure/aks/cluster-container-registry-integration)

## 5. Limpe a sandbox

Encerre o `port-forward` e gere um plano de destruição apontando para o mesmo backend e estado de DEV.

```powershell
$nodeResourceGroup = az aks show --resource-group $rg --name $aks --query nodeResourceGroup -o tsv
$destroyPlan = "destroy-$(Get-Date -Format yyyyMMdd-HHmmssfff).tfplan"
terraform "-chdir=$iac" plan -destroy "-var-file=$devConfig" "-out=$destroyPlan"
if ($LASTEXITCODE -ne 0) { throw 'Falha ao gerar o plano de destruição.' }
```

Após revisar o plano de destruição, aplique e confirme a remoção dos dois grupos.

```powershell
terraform "-chdir=$iac" apply $destroyPlan
if ($LASTEXITCODE -ne 0) { throw 'Falha ao remover a infraestrutura de DEV.' }
az group exists --name $rg
az group exists --name $nodeResourceGroup
```

O resultado esperado para os dois grupos é `false`. A conta de estado foi preparada fora do lab. Confirme quem é o responsável por ela antes de limpar dados de armazenamento. Mantenha o diretório `.lab/`, os planos, o estado e as credenciais fora do Git.
