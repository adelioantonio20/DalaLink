# Changelog

Todas as alterações relevantes do projecto **Não Te Errites** são registadas neste ficheiro.

O formato segue [Keep a Changelog](https://keepachangelog.com/pt/1.1.0/) e versionamento semântico ([SemVer](https://semver.org/)).

---

## [0.6.0] - 2026-11-22

### Adicionado (Fase 4 — Multiplayer em Tempo Real, Matchmaking e Reconexão)
- **Game Runtime (`backend/src/game-runtime/`):** Orquestração de partidas vivas com estado autoritativo no servidor, histórico append-only de eventos, janelas de reconexão automática (`RF10`), `activeGameId` em `/api/v1/users/me` e actualização automática de estatísticas/ranking.
- **Matchmaking Automático P2P (`backend/src/matchmaking/`):** Emparelhamento automático de 2 ou 4 jogadores com criação imediata de sala pública (`BLUE/GREEN` em 2J e `BLUE/PURPLE/GREEN/RED` anti-horário em 4J).
- **WebSockets `/ws/game` (`backend/src/realtime/game.gateway.ts`):** Protocolo completo em tempo real (`room:join`, `room:ready`, `room:countdown`, `game:started`, `game:roll_dice`, `game:move_piece`, `game:reaction` com anti-spam, `game:resign`, `game:player_disconnected`, `game:player_reconnected` e `game:sync_request` -> `game:state_snapshot`).
- **Histórico & Classificação (`backend/src/games/`):** Endpoints `GET /api/v1/games/history`, `GET /api/v1/games/:gameId`, `GET /api/v1/games/:gameId/events` e `GET /api/v1/leaderboard`.
- **Testes E2E Multiplayer (`backend/test/multiplayer-realtime.spec.ts`):** 19/19 testes verdes com clientes Socket.IO reais.
- **Mobile Flutter (`mobile/`) & APK Google Drive:** Adicionado `ApiClient` configurável em `Perfil & Definições` (`/health/ready`), compilado `nao-te-errites-v0.6.0-fase4.apk` e gravado no Google Drive do Product Owner.

---

## [0.5.0] - 2026-11-22
- Fase 3 (Motor de Jogo Configurável Server-Authoritative): `RuleSetConfig` com gate `ADR-008`, `path-calculator.ts` (80 casas anti-horário), `CryptoDiceRng`, replay determinístico, 17/17 testes Jest verdes — **Aprovada pelo Product Owner**.

## [0.4.0] - 2026-11-22
- Fase 2 (Fundação Técnica): Infra Docker/CI, migração PostgreSQL MVP, Backend NestJS modular, App Flutter e APK — **Aprovada pelo Product Owner**.

## [0.3.0] - 2026-11-22
- Fecho da Fase 0 (`ADR-006..008`, `BOARD_SPEC.json` anti-horário) e Fase 1 (Design System, User Flows e protótipo clicável) — **Aprovada pelo Product Owner**.

## [0.2.0] - 2026-11-22
- Análise da imagem de referência (80 casas, corredores `1..9`) e representação digital interactiva.

## [0.1.0] - 2026-11-22
- Estrutura inicial de governação e documentação obrigatória do projecto (Fase 0).
