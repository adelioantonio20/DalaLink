# Estado do Projecto — Não Te Errites

- **Versão:** `0.6.0`
- **Fases Concluídas e Aprovadas:** `Fase 0` (Descoberta e Validação) · `Fase 1` (Design e Prototipagem) · `Fase 2` (Fundação Técnica) · `Fase 3` (Motor de Jogo Configurável)
- **Fase Actual:** `Fase 4 — Multiplayer em Tempo Real` (**ENTREGÁVEIS PRONTOS PARA APROVAÇÃO DO PO**)
- **Última Actualização:** 2026-11-22
- **Regra de Gate Activa:** Cada fase só avança para a etapa seguinte após aprovação formal dos seus entregáveis demonstráveis pelo Product Owner.

---

## 1. Painel de Fases (Roadmap V1.0)

| Fase | Nome | Estado | Responsáveis | Gate de Saída |
| :--- | :--- | :--- | :--- | :--- |
| **Fase 0** | Descoberta e Validação | **Concluída e Aprovada** | Coordenador, Agente 01, PO | Tabuleiro oficial (80 casas — Anti-horário), modelo P2P e base aprovados |
| **Fase 1** | Design e Prototipagem | **Concluída e Aprovada** | Agente 05 (UI/UX), PO | `DESIGN_SYSTEM.md`, `USER_FLOWS.md` e protótipo clicável aprovados |
| **Fase 2** | Fundação Técnica | **Concluída e Aprovada** | Agente 02, Agente 03, Agente 06, Agente 08 | Backend NestJS, migração PostgreSQL MVP, Docker/CI, App Flutter e APK |
| **Fase 3** | Motor de Jogo | **Concluída e Aprovada** | Agente 04 (Game Engine), Agente 07 | Motor puro server-authoritative (80 casas anti-horário + corredores `1..9`) configurável (`ADR-008`) |
| **Fase 4** | Multiplayer | **Aguardando Aprovação do PO** | Agente 02, Agente 03, Agente 07 | Salas privadas 2J/4J, matchmaking automático 2J/4J, WebSockets `/ws/game`, reconexão automática (`RF10`), histórico/ranking, 19/19 testes E2E verdes e APK no Google Drive |
| **Fase 5** | Administração | **Próxima (após aprovação da Fase 4)** | Agente 02, Web Admin | Dashboard administrativo, gestão de contas, partidas/replay, denúncias, logs de auditoria |
| **Fase 6** | Testes e Piloto | Após Fase 5 | Agente 07 (QA/Seg), Agente 08 | Testes funcionais, carga, segurança, matriz Android, piloto com jogadores |
| **Fase 7** | Componente Financeira | **SUSPENSA / CONDICIONADA** | Jurídico + ISJ + Equipa Técnica | **Parecer jurídico favorável + licenciamento Lei n.º 17/24 e ISJ** |
| **Fase 8** | Lançamento (MVP) | Após Fase 6 + `PO-009` | Agente 08, PO | Produção, Google Play, privacidade, termos, monitorização, suporte |

---

## 2. Entregáveis Demonstráveis da Fase 4 (Prontos para Validação)

| Entregável | Localização | Verificação |
| :--- | :--- | :--- |
| Orquestrador de Partidas Vivas & Reconexão | [`backend/src/game-runtime/game-runtime.service.ts`](./backend/src/game-runtime/game-runtime.service.ts) | Sessões activas, deadlines de turno/reconexão, histórico e ranking |
| Matchmaking Automático P2P (2J e 4J) | [`backend/src/matchmaking/matchmaking.service.ts`](./backend/src/matchmaking/matchmaking.service.ts) | Emparelhamento automático + criação de sala pública validados em E2E |
| Protocolo WebSocket Completo (`/ws/game`) | [`backend/src/realtime/game.gateway.ts`](./backend/src/realtime/game.gateway.ts) | `room:join`, `room:ready`, `game:started`, `game:roll_dice`, `game:move_piece`, `game:reaction`, `game:resign`, `game:sync_request` |
| APIs de Histórico, Eventos e Classificação | [`backend/src/games/games.controller.ts`](./backend/src/games/games.controller.ts), [`backend/src/games/leaderboard.controller.ts`](./backend/src/games/leaderboard.controller.ts) | `/games/history`, `/games/:id/events`, `/leaderboard` |
| Testes E2E Multiplayer com Sockets Reais | [`backend/test/multiplayer-realtime.spec.ts`](./backend/test/multiplayer-realtime.spec.ts) | **19/19 testes Jest verdes** (3/3 suites) |
| App Flutter + APK Release no Google Drive | [`mobile/lib/core/network/api_client.dart`](./mobile/lib/core/network/api_client.dart) + `nao-te-errites-v0.6.0-fase4.apk` | `flutter analyze`, `flutter test`, APK enviado ao Google Drive |
