# Arquitetura

Organização, camadas, responsabilidades, limites e direção das dependências adotadas.

## Definições

Uma aplicação Spring Boot em Java 21 expõe o controlador de demonstração e o Actuator na porta 8080. Compose e Kubernetes publicam o backend para o front por `backend:8080`. O Dockerfile compila e empacota com Maven e executa o JAR como usuário sem privilégios.
