# Painel Administrativo Web — Não Te Errites (Fase 5)

Aplicação web leve de supervisão e operação ligada às rotas RBAC `/api/v1/admin/*` do backend NestJS.

## Funcionalidades
- Autenticação administrativa separada (`POST /api/v1/admin/auth/login`) com perfis RBAC (`SUPER_ADMIN`, `MODERATOR`, `SUPPORT`, `AUDITOR`).
- Dashboard de indicadores (`GET /api/v1/admin/metrics/overview`) com monitorização do bloqueio financeiro (`ADR-005`) e estado das regras pendentes (`ADR-008`).
- Gestão de contas (`GET /api/v1/admin/users`, `PATCH /api/v1/admin/users/:id/status`) com revogação imediata de sessões ao suspender/banir.
- Gestão de partidas e **Inspector de Replay Determinístico** (`GET /api/v1/admin/games/:id/replay`).
- Gestão de denúncias (`GET /api/v1/admin/reports`, `PATCH /api/v1/admin/reports/:id`).
- Registo imutável de auditoria (`GET /api/v1/admin/audit-logs`).

## Como Executar Localmente
Sirva esta pasta com qualquer servidor estático (ex.: `npx serve .` ou `python3 -m http.server 8080`) com o backend NestJS activo em `http://localhost:3000`.
