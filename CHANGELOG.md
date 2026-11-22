# Changelog

Todas as alterações relevantes do projecto **Não Te Errites** são registadas neste ficheiro.

O formato segue [Keep a Changelog](https://keepachangelog.com/pt/1.1.0/) e versionamento semântico ([SemVer](https://semver.org/)).

---

## [0.3.0] - 2026-11-22

### Fecho da Fase 0 (Decisões do Product Owner)
- Congelado [`docs/BOARD_SPEC.json`](./docs/BOARD_SPEC.json) (`v1.1.0`) com a **Disposição Original da Imagem (Anti-horário)** formalmente aprovada pelo Product Owner (`ADR-006`).
- Registados `ADR-007` (modelo de intermediação tecnológica P2P sem dinheiro real no MVP) e `ADR-008` (motor de jogo com regras tradicionais não confirmadas mantidas estritamente configuráveis e pendentes de aprovação em [`docs/GAME_RULES.md`](./docs/GAME_RULES.md)).

### Adicionado (Fase 1 — Design e Prototipagem)
- [`docs/DESIGN_SYSTEM.md`](./docs/DESIGN_SYSTEM.md) — Identidade visual, paleta oficial das 4 cores do tabuleiro, tipografia, ergonomia Android e tokens prontos para Flutter.
- [`docs/USER_FLOWS.md`](./docs/USER_FLOWS.md) — Fluxos completos de utilização (OTP `+244`, Lobby, Salas 2J/4J, Matchmaking P2P, Partida, Reconexão, Histórico, Classificação e Moderação).
- Protótipo navegável interactivo Android-first (`prototipo_ui_ux_fase1.html`) com os 7 ecrãs do MVP e o tabuleiro oficial aprovado de 80 casas na Disposição Original Anti-horário.

---

## [0.2.0] - 2026-11-22

### Adicionado
- Análise detalhada da imagem física de referência do tabuleiro tradicional angolano (`80` casas no percurso principal, `4` corredores `1..9`, `8` casas `F`, `4` casas `FICHA`, `4` bases Azul/Vermelho/Verde/Roxo, `16` peças e área central `META`).
- [`docs/BOARD_SPEC.json`](./docs/BOARD_SPEC.json) e representação digital interactiva (`tabuleiro_nao_te_errites.html`).

---

## [0.1.0] - 2026-11-22

### Adicionado (Fase 0 — Descoberta, Estruturação e Governação)
- Criada estrutura base de governação e documentação obrigatória do projecto (`README.md`, `GOVERNANCE.md`, `docs/PRD.md`, `docs/GAME_RULES.md`, `docs/ARCHITECTURE.md`, `docs/DATABASE_SCHEMA.md`, `docs/API_DOCUMENTATION.md`, `docs/SECURITY.md`, `docs/TESTING_STRATEGY.md`, `docs/DEPLOYMENT.md`, `docs/LEGAL_COMPLIANCE_AO.md`, `DECISIONS.md`, `PROJECT_STATUS.md`, `CHANGELOG.md`, `.gitignore`).
