# Estado do Projecto — Não Te Errites

- **Versão:** `0.4.0`
- **Fases Concluídas:** `Fase 0` (Descoberta e Validação) · `Fase 1` (Design e Prototipagem)
- **Fase Actual:** `Fase 2 — Fundação Técnica` (**ENTREGÁVEIS PRONTOS PARA APROVAÇÃO DO PO**)
- **Última Actualização:** 2026-11-22
- **Regra de Gate Activa:** Cada fase só avança para a etapa seguinte após aprovação formal dos seus entregáveis demonstráveis pelo Product Owner.

---

## 1. Painel de Fases (Roadmap V1.0)

| Fase | Nome | Estado | Responsáveis | Gate de Saída |
| :--- | :--- | :--- | :--- | :--- |
| **Fase 0** | Descoberta e Validação | **Concluída** | Coordenador, Agente 01, PO | Tabuleiro oficial (80 casas — Anti-horário), modelo P2P e base de produto aprovados pelo PO |
| **Fase 1** | Design e Prototipagem | **Concluída e Aprovada** | Agente 05 (UI/UX), PO | `DESIGN_SYSTEM.md`, `USER_FLOWS.md` e protótipo clicável aprovados |
| **Fase 2** | Fundação Técnica | **Aguardando Aprovação do PO** | Agente 02, Agente 03, Agente 06, Agente 08 | Backend NestJS + PostgreSQL migration + Docker/CI + App Flutter (`OfficialBoardPainter`) + testes verdes + primeiro APK compilado |
| **Fase 3** | Motor de Jogo | **Próxima (após aprovação da Fase 2)** | Agente 04 (Game Engine), Agente 07 | Estrutura técnica modular do motor de 80 casas anti-horário + `RuleSetConfig` mantendo configuráveis e pendentes de aprovação todas as regras tradicionais ainda não confirmadas |
| **Fase 4** | Multiplayer | Após aprovação da Fase 3 | Agente 02, Agente 03, Agente 07 | Salas privadas 2J/4J, convites, matchmaking P2P, WS em tempo real, reconexão |
| **Fase 5** | Administração | Após Fase 4 | Agente 02, Web Admin | Dashboard, contas, partidas/replay, denúncias, logs de auditoria, métricas |
| **Fase 6** | Testes e Piloto | Após Fase 5 | Agente 07 (QA/Seg), Agente 08 | Testes funcionais, carga, segurança, matriz Android, piloto com jogadores |
| **Fase 7** | Componente Financeira | **SUSPENSA / CONDICIONADA** | Jurídico + ISJ + Equipa Técnica | **Parecer jurídico favorável + licenciamento Lei n.º 17/24 e ISJ** |
| **Fase 8** | Lançamento (MVP) | Após Fase 6 + `PO-009` | Agente 08, PO | Produção, Google Play, privacidade, termos, monitorização, suporte |

---

## 2. Entregáveis Demonstráveis da Fase 2 (Prontos para Validação)

| Entregável | Localização | Verificação |
| :--- | :--- | :--- |
| Infraestrutura Local & CI | [`infra/docker-compose.yml`](./infra/docker-compose.yml), [`infra/.env.example`](./infra/.env.example), [`.github/workflows/ci.yml`](./.github/workflows/ci.yml) | Pronto |
| Migração PostgreSQL MVP (13 entidades + suporte Auth/Social, zero tabelas financeiras) | [`backend/db/migrations/001_initial_mvp_schema.sql`](./backend/db/migrations/001_initial_mvp_schema.sql) | Pronto |
| Backend NestJS Modular (Auth OTP `+244`, Users, Rooms 2J/4J, Matchmaking, WebSocket `/ws/game`, Board Spec Loader) | [`backend/src/`](./backend/src/) | `tsc` + 6/6 Jest + `nest build` |
| Aplicação Mobile Flutter (Android/iOS, 7 ecrãs, `OfficialBoardPainter` 80 casas anti-horário) | [`mobile/lib/`](./mobile/lib/) | `flutter analyze` + `flutter test` + APK |
| Conformidade ADR-005 (Bloqueio Financeiro) | Bloqueado em config (`loadAppConfig`) e UI (`BoardSpec.financialModuleEnabled = false`) | Verificado em testes automatizados |
