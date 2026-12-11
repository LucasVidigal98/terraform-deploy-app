# Arquitetura

Organização, camadas, responsabilidades, limites e direção das dependências adotadas.

## Definições

A SPA Angular standalone consulta `GET /api/hello` na mesma origem. O NGINX na porta 8080 serve os arquivos compilados e remove o prefixo `/api` ao encaminhar a chamada para `backend:8080`. O mesmo DNS funciona em Compose e no namespace `aks-lab`.
