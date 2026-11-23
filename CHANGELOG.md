# Changelog

Todas as alterações relevantes do projecto **Não Te Errites** são registadas neste ficheiro.

O formato segue [Keep a Changelog](https://keepachangelog.com/pt/1.1.0/) e versionamento semântico ([SemVer](https://semver.org/)).

---

## [0.5.0] - 2026-11-22

### Adicionado (Fase 3 — Motor de Jogo Configurável Server-Authoritative)
- **Motor de Jogo Modular (`backend/src/game-engine/`):**
  - `types.ts` — Modelo de estado imutável (`GameState`, `PieceState`, `PlayerState`, `GameEvent`, `LegalMove`, `GameResult`).
  - `rules.config.ts` — `RuleSetConfig` 100% parametrizado mantendo todas as regras tradicionais não confirmadas (`R-06` a `R-20`) marcadas como `PENDING_PO_APPROVAL` com gate obrigatório `assertRulesApprovedForProduction` (`ADR-008`).
  - `rng.ts` — Gerador server-side criptograficamente seguro (`CryptoDiceRng` via `node:crypto` `randomInt`).
  - `path-calculator.ts` — Matemática exacta do percurso anti-horário de 80 casas + corredores finais individuais (`1..9`) + `META` (85 passos totais).
  - `engine.ts` — Máquina de estados pura com validação de turno, anti-replay por sequência (`expectedSeq`), políticas configuráveis de saída da base, casas seguras (`F`/`FICHA`), capturas, barreiras, entrada na `META`, penalização por repetições, desistência 2J/4J e `replayEvents()` determinístico para auditoria.
  - `game-engine.controller.ts` — Endpoint `GET /api/v1/engine/status` expondo topologia aprovada e regras pendentes de confirmação.
- **Testes Automatizados (`backend/test/game-engine.spec.ts`):** 17/17 testes verdes (incluindo verificação de múltiplos perfis de regras sem hardcoding, testes anti-batota e 40 partidas completas aleatórias com verificação de replay determinístico).
- **Aplicação Mobile Flutter (`mobile/`):** Adicionada animação interactiva de demonstração da volta completa de 85 passos (80 casas anti-horário + corredor `1..9` + `META`) no `OfficialBoardPainter` e folha de estado das regras pendentes do PO, com nova compilação de `app-release.apk`.

---

## [0.4.0] - 2026-11-22
- Fase 2 (Fundação Técnica): Infraestrutura Docker/CI, migração PostgreSQL MVP (`001_initial_mvp_schema.sql`), Backend NestJS modular, Aplicação Mobile Flutter Android/iOS e primeira compilação de `app-release.apk` — **Aprovada pelo Product Owner**.

## [0.3.0] - 2026-11-22
- Fecho da Fase 0 (`ADR-006..008`, `BOARD_SPEC.json` anti-horário) e Fase 1 (Design System, User Flows e protótipo clicável) — **Aprovada pelo Product Owner**.

## [0.2.0] - 2026-11-22
- Análise da imagem de referência (80 casas, corredores `1..9`) e representação digital interactiva.

## [0.1.0] - 2026-11-22
- Estrutura inicial de governação e documentação obrigatória do projecto (Fase 0).
