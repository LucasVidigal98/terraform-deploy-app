# Convenções da API

Rotas, verbos e status HTTP, DTOs, validação, requisições, respostas e erros; paginação e versionamento quando aplicáveis.

## Definições

`GET /hello` retorna HTTP 200 e JSON com `message` do tipo string. `GET /actuator/health` retorna o estado do Spring Boot e serve de probe de prontidão no AKS. O NGINX encaminha `/api/hello` para `/hello`.
