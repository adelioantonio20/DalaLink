# Changelog

Todas as alterações relevantes do projecto **Não Te Errites** são registadas neste ficheiro.

O formato segue [Keep a Changelog](https://keepachangelog.com/pt/1.1.0/) e versionamento semântico ([SemVer](https://semver.org/)).

---

## [0.4.0] - 2026-11-22

### Adicionado (Fase 2 — Fundação Técnica)
- **Infraestrutura & CI (`infra/`, `.github/workflows/ci.yml`):** Docker Compose com PostgreSQL 16 e Redis 7, `.env.example` sem segredos e pipeline CI para Backend e Flutter.
- **Base de Dados (`backend/db/migrations/001_initial_mvp_schema.sql`):** Esquema relacional completo das 13 entidades MVP + suporte OTP/sessões/bloqueios com as cores oficiais (`BLUE`, `RED`, `GREEN`, `PURPLE`) e zero tabelas financeiras.
- **Backend NestJS (`backend/`):** Módulos `health`, `auth` (validação `+244`, OTP com hash SHA-256, `SmsProvider` plugável, JWT + rotação de refresh token), `users`, `rooms` (2J/4J), `matchmaking`, `realtime` (WebSocket `/ws/game` autenticado) e carregamento da geometria aprovada em `game-engine/board-topology.ts` (sem inventar regras da Fase 3). Inclui 6 testes automatizados a passar.
- **Aplicação Mobile Flutter (`mobile/`):** Projecto Android + iOS com Design System oficial, `BoardSpec` (80 casas anti-horário + corredores `1..9`), `OfficialBoardPainter` (CustomPainter 60fps), todos os ecrãs MVP e testes automatizados.

---

## [0.3.0] - 2026-11-22

### Fecho da Fase 0 & Entrega da Fase 1 (Design e Prototipagem)
- Congelado [`docs/BOARD_SPEC.json`](./docs/BOARD_SPEC.json) com a **Disposição Original da Imagem (Anti-horário)** aprovada pelo Product Owner (`ADR-006`, `ADR-007`, `ADR-008`).
- Entregues [`docs/DESIGN_SYSTEM.md`](./docs/DESIGN_SYSTEM.md), [`docs/USER_FLOWS.md`](./docs/USER_FLOWS.md) e o protótipo navegável interactivo (`prototipo_ui_ux_fase1.html`) — **Aprovado pelo Product Owner**.

---

## [0.2.0] - 2026-11-22
- Análise da imagem de referência (80 casas, corredores `1..9`) e representação digital interactiva (`tabuleiro_nao_te_errites.html`).

## [0.1.0] - 2026-11-22
- Estrutura inicial de governação e documentação obrigatória do projecto (Fase 0).
