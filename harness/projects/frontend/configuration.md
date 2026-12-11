# Configuração

Inventário e localização de YAML, properties, .env, perfis, data sources e integrações; variáveis obrigatórias, padrões e precedência. Referencie a origem de secrets, nunca seus valores.

## Definições

`frontend/Dockerfile` compila a SPA a partir do lockfile npm. `frontend/nginx.conf` configura o upstream `backend:8080` e o endpoint de prontidão `/healthz`. A configuração entregue ao navegador usa URL relativa.
