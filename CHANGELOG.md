# Changelog

Todas as alterações relevantes do projecto **Não Te Errites** são registadas neste ficheiro.

O formato segue [Keep a Changelog](https://keepachangelog.com/pt/1.1.0/) e versionamento semântico ([SemVer](https://semver.org/)).

---

## [0.7.0] - 2026-11-29

### Adicionado (Fase 5 — Painel Administrativo, RBAC, Denúncias e Auditoria)
- **Auditoria Imutável (`backend/src/audit/`):** Serviço global append-only `AuditService` registando logins administrativos, submissão e resolução de denúncias, alterações de estado de contas e inspecções de replay.
- **Denúncias (`backend/src/reports/`):** Endpoint `POST /api/v1/reports` para jogadores e gestão administrativa completa (`OPEN`, `IN_REVIEW`, `RESOLVED`, `DISMISSED`).
- **Administração & RBAC (`backend/src/admin/`):** Autenticação administrativa isolada (`scrypt` + JWT administrativo), perfis `SUPER_ADMIN`, `MODERATOR`, `SUPPORT`, `AUDITOR`, endpoints `/api/v1/admin/metrics/overview`, `/users`, `/users/:id/status` (com revogação imediata de sessões activas), `/games`, `/games/:id/replay` (verificação determinística `replayVerified`), `/reports` e `/audit-logs`.
- **Painel Web Administrativo (`admin/`):** Aplicação web `admin/index.html` + artefacto interactivo `painel_admin_fase5.html`.
- **Testes Automatizados (`backend/test/admin-phase5.spec.ts`):** 22/22 testes verdes em 4 suites.
- **App Mobile (`mobile/`), APK & Manual PDF:** Adicionado fluxo interactivo de **Denúncias e Suporte** em `Perfil & Definições`, compilado `nao-te-errites-v0.7.0-fase5.apk`, gerado manual curto [`docs/Manual_Instalacao_Nao_Te_Errites_Android.pdf`](./docs/Manual_Instalacao_Nao_Te_Errites_Android.pdf) e ambos gravados na pasta `Não Te Errites` do Google Drive.
- **GitHub Sync:** Push efectuado para `adelioantonio20/DalaLink` (`main`).

---

## [0.6.0] - 2026-11-22
- Fase 4 (Multiplayer em Tempo Real): WebSockets `/ws/game`, matchmaking automático 2J/4J, reconexão `RF10`, histórico/ranking, 19/19 testes E2E verdes e APK no Google Drive — **Aprovada pelo Product Owner**.

## [0.5.0] - 2026-11-22
- Fase 3 (Motor de Jogo Configurável Server-Authoritative) — **Aprovada pelo Product Owner**.

## [0.4.0] - 2026-11-22
- Fase 2 (Fundação Técnica Backend, DB, Docker/CI e Flutter) — **Aprovada pelo Product Owner**.

## [0.3.0] - 2026-11-22
- Fecho da Fase 0 (`ADR-006..008`, `BOARD_SPEC.json` anti-horário) e Fase 1 (Design System, User Flows e protótipo clicável) — **Aprovada pelo Product Owner**.
