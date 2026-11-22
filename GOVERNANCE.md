# PROJECT GOVERNANCE — NÃO TE ERRITES

Este documento estabelece a governação técnica, os princípios obrigatórios de engenharia e o plano de orquestração dos agentes **Google Gemini / Antigravity** para o desenvolvimento da plataforma **Não Te Errites**.

---

## 1. Missão

Construir uma plataforma de jogo de tabuleiro multiplayer **Android-first** de qualidade de produção para **Angola**, utilizando o [Product Requirements Document (`docs/PRD.md`)](./docs/PRD.md) aprovado como fonte única de verdade.

---

## 2. Princípios Obrigatórios de Engenharia

1. Ler e compreender o PRD completo antes de escrever qualquer código.
2. **Nunca inventar regras de negócio nem mecânicas tradicionais do jogo.**
3. Solicitar aprovação explícita do Product Owner sempre que um requisito for ambíguo ou estiver em aberto.
4. Desenhar uma arquitectura modular, testável e sustentável.
5. Utilizar **Flutter / Dart** para a aplicação mobile (Android-first, preparada para iOS).
6. Utilizar um **backend server-authoritative** para todas as decisões de partida.
7. **Nunca confiar** em resultados de dados ou validações de movimento vindos do cliente mobile.
8. Implementar **testes automatizados** para todas as mecânicas do motor de jogo.
9. Utilizar **PostgreSQL** como base de dados relacional principal (e Redis para estado efémero/filas).
10. Utilizar **WebSockets** para comunicação multiplayer em tempo real.
11. Documentar continuamente APIs, esquemas de base de dados e decisões arquitecturais.
12. Implementar controlos de segurança desde o início (security by design).
13. Manter ambientes separados de **desenvolvimento**, **testes/staging** e **produção**.
14. Nunca expor segredos, tokens ou credenciais no código-fonte.
15. **Não activar, nem simular**, apostas com dinheiro real, depósitos, levantamentos ou prémios monetários sem parecer jurídico documentado e autorização legal expressa (ver [`docs/LEGAL_COMPLIANCE_AO.md`](./docs/LEGAL_COMPLIANCE_AO.md)).

---

## 3. Governação de Desenvolvimento

- O **Agente Coordenador (Tech Lead / Project Orchestrator)** coordena todos os agentes especializados.
- Cada agente trabalha exclusivamente dentro das fronteiras do seu módulo atribuído.
- Interfaces e contratos entre módulos (`docs/ARCHITECTURE.md`, `docs/API_DOCUMENTATION.md`, `docs/DATABASE_SCHEMA.md`) devem ser congelados **antes** de trabalho paralelo.
- Todo o código é versionado em Git com histórico limpo e commits rastreáveis.
- Nenhuma funcionalidade está concluída sem testes automatizados e testes de aceitação.
- Alterações críticas (motor de jogo, autenticação, sincronização, segurança, esquema DB) exigem revisão obrigatória.
- O registo de progresso (`PROJECT_STATUS.md`), decisões (`DECISIONS.md`) e alterações (`CHANGELOG.md`) deve ser mantido actualizado em cada marco.
- O **Product Owner** tem autoridade final sobre todas as decisões de produto.
- **Nunca sacrificar segurança, correcção ou manutenibilidade** para acelerar a geração de código.

---

## 4. Orquestração dos Agentes Gemini / Antigravity

```mermaid
flowchart TD
    PO["Product Owner (Decisões de Produto & Aprovação)"]
    COORD["Agente Coordenador (Tech Lead / Project Orchestrator)"]

    A01["Agente 01: Arquitectura"]
    A02["Agente 02: Backend"]
    A03["Agente 03: Mobile Android (Flutter)"]
    A04["Agente 04: Game Engine"]
    A05["Agente 05: UI/UX"]
    A06["Agente 06: Database"]
    A07["Agente 07: QA e Segurança"]
    A08["Agente 08: DevOps"]

    PO <--> COORD
    COORD --> A01
    COORD --> A02
    COORD --> A03
    COORD --> A04
    COORD --> A05
    COORD --> A06
    COORD --> A07
    COORD --> A08
```

### Matriz de Responsabilidades por Agente

| Agente | Especialidade | Módulos / Artefactos Principais | Dependências Críticas |
| :--- | :--- | :--- | :--- |
| **Coordenador** | Tech Lead / Project Orchestrator | `GOVERNANCE.md`, `PROJECT_STATUS.md`, `DECISIONS.md`, `CHANGELOG.md`, revisão cruzada e controlo de gates | Aprovação do Product Owner |
| **Agente 01** | Arquitectura | `docs/ARCHITECTURE.md`, `docs/API_DOCUMENTATION.md`, contratos partilhados, ADRs | PRD V1.0 + Decisões PO |
| **Agente 02** | Backend | `backend/` (Auth OTP, Perfis, Salas, Matchmaking, WebSockets, Admin API) | Arquitectura + Schema DB |
| **Agente 03** | Mobile Android (Flutter) | `mobile/` (Ecrãs, Tabuleiro, Animações, Cliente WS, Reconexão, Optimização Android) | UI/UX + Contratos API/WS |
| **Agente 04** | Game Engine | `backend/src/game-engine/` (Regras puras, RNG server-side, máquina de estados, replay, testes) | `docs/GAME_RULES.md` aprovado pelo PO |
| **Agente 05** | UI/UX | Identidade visual, wireframes, protótipo navegável, Design System, fluxos | PRD V1.0 + Decisões de marca (PO-008) |
| **Agente 06** | Database | `docs/DATABASE_SCHEMA.md`, migrações PostgreSQL, índices, modelação Redis | Arquitectura |
| **Agente 07** | QA e Segurança | `docs/TESTING_STRATEGY.md`, `docs/SECURITY.md`, testes E2E, carga, auditoria de fraude | Módulos implementados |
| **Agente 08** | DevOps | `docs/DEPLOYMENT.md`, `infra/`, Docker, CI/CD, backups, monitorização, Google Play | Fundação Backend/Mobile |

---

## 5. Ordem Obrigatória de Execução

Não é permitido que todos os agentes iniciem implementação simultaneamente sem contratos definidos. A sequência obrigatória é:

1. **Coordenador + Arquitectura (Agente 01):** Congelar arquitectura, ADRs e contratos entre módulos após fecho das questões de produto.
2. **UI/UX (Agente 05):** Preparar identidade visual, wireframes, Design System e protótipo navegável para validação do PO.
3. **Database (Agente 06) e Backend (Agente 02):** Construir fundação técnica (repositório, migrações PostgreSQL, Redis, autenticação e estrutura base).
4. **Game Engine (Agente 04):** Implementar e testar exaustivamente todas as regras tradicionais aprovadas em `docs/GAME_RULES.md` (100% determinístico e testado).
5. **Mobile Android (Agente 03):** Implementar a aplicação Flutter e integrá-la com REST/WebSockets, salas, matchmaking e reconexão.
6. **QA e Segurança (Agente 07):** Validar módulos isolados, partidas completas de 2 e 4 jogadores, reconexões, carga e controlos de segurança.
7. **DevOps (Agente 08):** Preparar ambientes (`dev`, `staging`, `prod`), CI/CD, backups, monitorização e empacotamento Google Play.
8. **Auditoria Independente:** Validar os componentes críticos antes da entrada em produção (e obrigatoriamente antes de qualquer estudo técnico da Fase 7).

---

## 6. Definição de Concluído (Definition of Done — DoD)

Nenhuma funcionalidade pode ser marcada como concluída apenas porque um agente gerou código. Cada entrega deve cumprir todos os critérios seguintes:

- [ ] Código implementado conforme a arquitectura e contratos aprovados.
- [ ] Testes automatizados (unitários e/ou integração) escritos e a passar.
- [ ] Validação funcional concluída contra os requisitos do PRD.
- [ ] Revisão de segurança adequada ao nível de risco do módulo.
- [ ] Documentação técnica e de produto actualizada.
- [ ] Tratamento explícito de erros e estados de falha (incluindo perda de rede).
- [ ] Registo das alterações em `CHANGELOG.md` e actualização de `PROJECT_STATUS.md`.
- [ ] Aprovação do Product Owner no fecho do marco.
