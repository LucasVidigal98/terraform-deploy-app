# Testes unitários

Ferramentas, organização, execução, mocks/fakes/stubs e cobertura. Testes unitários devem verificar comportamentos sem banco, rede ou infraestrutura externa. Metas de cobertura somente quando definidas.

## Definições

`mvn test` exercita `/hello` e `/actuator/health` em HTTP com o servidor iniciado em porta aleatória. O estágio Maven do Dockerfile também executa os testes ao empacotar.
