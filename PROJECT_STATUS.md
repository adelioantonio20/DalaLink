# Estado do Projecto — Não Te Errites

- **Versão:** `0.8.0` (Aplicação Android 100% Jogável — Regras Oficiais `v1.0.0-official-po` Aprovadas)
- **Fases Concluídas:** `Fase 0` · `Fase 1` · `Fase 2` · `Fase 3` · `Fase 4` · `Fase 5` + **APK Jogável (vs IA, Passa-e-Joga 2J/4J e Online WebSockets)**
- **Última Actualização:** 2026-12-08
- **Repositório GitHub:** Branch dedicada `nao-te-errites` em `adelioantonio20/DalaLink`.

---

## 1. Painel de Fases (Roadmap V1.0)

| Fase | Nome | Estado | Responsáveis | Gate de Saída |
| :--- | :--- | :--- | :--- | :--- |
| **Fase 0** | Descoberta e Validação | **Concluída e Aprovada** | Coordenador, Agente 01, PO | Tabuleiro oficial (80 casas — Anti-horário), modelo P2P e base aprovados |
| **Fase 1** | Design e Prototipagem | **Concluída e Aprovada** | Agente 05 (UI/UX), PO | `DESIGN_SYSTEM.md`, `USER_FLOWS.md` e protótipo clicável aprovados |
| **Fase 2** | Fundação Técnica | **Concluída e Aprovada** | Agente 02, Agente 03, Agente 06, Agente 08 | Backend NestJS, migração PostgreSQL MVP, Docker/CI, App Flutter e APK |
| **Fase 3** | Motor de Jogo | **Concluída e Aprovada** | Agente 04 (Game Engine), Agente 07 | Motor puro server-authoritative (80 casas anti-horário + corredores `1..9`) configurável (`ADR-008`) |
| **Fase 4** | Multiplayer | **Concluída e Aprovada** | Agente 02, Agente 03, Agente 07 | Salas 2J/4J, matchmaking automático, WebSockets `/ws/game`, reconexão `RF10`, histórico/ranking |
| **Fase 5** | Administração | **Aguardando Aprovação do PO** | Agente 02, Web Admin | Painel Web (`admin/`), APIs `/api/v1/admin/*` com RBAC, denúncias (`/reports`), `audit_logs` append-only, replay determinístico verificado, 22/22 testes verdes, APK `v0.7.0` e Manual PDF no Google Drive |
| **Fase 6** | Testes e Piloto | **Próxima (após aprovação da Fase 5)** | Agente 07 (QA/Seg), Agente 08 | Testes de carga, auditoria de segurança, matriz Android e piloto com utilizadores |
| **Fase 7** | Componente Financeira | **SUSPENSA / CONDICIONADA** | Jurídico + ISJ + Equipa Técnica | **Parecer jurídico favorável + licenciamento Lei n.º 17/24 e ISJ** |
| **Fase 8** | Lançamento (MVP) | Após Fase 6 + `PO-009` | Agente 08, PO | Produção, Google Play, privacidade, termos, monitorização, suporte |

---

## 2. Entregáveis Demonstráveis da Fase 5

| Entregável | Localização | Verificação |
| :--- | :--- | :--- |
| APIs Administrativas + RBAC (`SUPER_ADMIN`, `MODERATOR`, `SUPPORT`, `AUDITOR`) | [`backend/src/admin/`](./backend/src/admin/) | Isolamento total de tokens jogador vs admin + testes RBAC |
| Gestão de Denúncias (`POST /api/v1/reports` & resolução admin) | [`backend/src/reports/`](./backend/src/reports/) | Ciclo completo testado |
| Auditoria Append-Only (`audit_logs`) & Replay Determinístico | [`backend/src/audit/`](./backend/src/audit/), `GET /api/v1/admin/games/:id/replay` | `replayVerified: true`, **22/22 testes Jest verdes** |
| Painel Administrativo Web | [`admin/index.html`](./admin/index.html) + artefacto `painel_admin_fase5.html` | Pronto para demonstração e ligação ao backend |
| APK Actualizado (`v0.7.0`) + Manual PDF de Instalação Android | `nao-te-errites-v0.7.0-fase5.apk` + [`docs/Manual_Instalacao_Nao_Te_Errites_Android.pdf`](./docs/Manual_Instalacao_Nao_Te_Errites_Android.pdf) | Carregados na pasta `Não Te Errites` do Google Drive |
