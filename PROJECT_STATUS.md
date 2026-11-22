# Estado do Projecto — Não Te Errites

- **Versão:** `0.3.0`
- **Fase Concluída:** `Fase 0 — Descoberta e Validação` (**FECHADA**)
- **Fase Actual:** `Fase 1 — Design e Prototipagem` (**ENTREGÁVEIS PRONTOS PARA APROVAÇÃO DO PO**)
- **Última Actualização:** 2026-11-22
- **Regra de Gate Activa:** Cada fase só avança para a etapa seguinte após aprovação formal dos seus entregáveis demonstráveis pelo Product Owner.

---

## 1. Painel de Fases (Roadmap V1.0)

| Fase | Nome | Estado | Responsáveis | Gate de Saída |
| :--- | :--- | :--- | :--- | :--- |
| **Fase 0** | Descoberta e Validação | **Concluída** | Coordenador, Agente 01, PO | Tabuleiro oficial (80 casas — Anti-horário), modelo P2P e base de produto aprovados pelo PO |
| **Fase 1** | Design e Prototipagem | **Aguardando Aprovação do PO** | Agente 05 (UI/UX), PO | Aprovação de `DESIGN_SYSTEM.md`, `USER_FLOWS.md` e protótipo clicável `prototipo_ui_ux_fase1.html` |
| **Fase 2** | Fundação Técnica | **Próxima (após aprovação da Fase 1)** | Agente 02, Agente 03, Agente 06, Agente 08 | Monorepo (`backend/`, `mobile/`, `infra/`), migrações PostgreSQL, Redis, Auth OTP, app Flutter compilável (APK) |
| **Fase 3** | Motor de Jogo | Após aprovação da Fase 2 | Agente 04 (Game Engine), Agente 07 | Estrutura técnica modular do motor de 80 casas anti-horário + `RuleSetConfig` com regras tradicionais não confirmadas mantidas configuráveis e pendentes de aprovação |
| **Fase 4** | Multiplayer | Após aprovação da Fase 3 | Agente 02, Agente 03, Agente 07 | Salas privadas 2J/4J, convites, matchmaking P2P, WS em tempo real, reconexão |
| **Fase 5** | Administração | Após Fase 4 | Agente 02, Web Admin | Dashboard, contas, partidas/replay, denúncias, logs de auditoria, métricas |
| **Fase 6** | Testes e Piloto | Após Fase 5 | Agente 07 (QA/Seg), Agente 08 | Testes funcionais, carga, segurança, matriz Android, piloto com jogadores |
| **Fase 7** | Componente Financeira | **SUSPENSA / CONDICIONADA** | Jurídico + ISJ + Equipa Técnica | **Parecer jurídico favorável + licenciamento Lei n.º 17/24 e ISJ** |
| **Fase 8** | Lançamento (MVP) | Após Fase 6 + `PO-009` | Agente 08, PO | Produção, Google Play, privacidade, termos, monitorização, suporte |

---

## 2. Entregáveis Demonstráveis da Fase 1 (Prontos para Validação)

| Entregável | Localização | Estado |
| :--- | :--- | :--- |
| Identidade Visual & Design System (Tokens Flutter Android-First) | [`docs/DESIGN_SYSTEM.md`](./docs/DESIGN_SYSTEM.md) | **Pronto para Aprovação** |
| Fluxos de Utilização & Wireframes Funcionais (PRD 3.1–3.6) | [`docs/USER_FLOWS.md`](./docs/USER_FLOWS.md) | **Pronto para Aprovação** |
| Protótipo Navegável Interactivo (7 ecrãs Android + Tabuleiro Oficial Anti-horário) | Artefacto `prototipo_ui_ux_fase1.html` | **Pronto para Aprovação** |
| Especificação Oficial Congelada do Tabuleiro (80 casas — Anti-horário) | [`docs/BOARD_SPEC.json`](./docs/BOARD_SPEC.json) | **Aprovado pelo PO** |

---

## 3. Requisitos Operacionais Pendentes

1. **Gate Fase 1 → Fase 2:** Aprovação expressa do Product Owner aos entregáveis da Fase 1 (`DESIGN_SYSTEM.md`, `USER_FLOWS.md` e `prototipo_ui_ux_fase1.html`).
2. **Integração Google Drive (para entrega do APK no final):** Conectar o plugin `gdrive` para permitir gravar automaticamente o ficheiro `.apk` compilado no Google Drive pessoal do Product Owner.
3. **Regras Tradicionais Dinâmicas (`R-06`..`R-20`):** Mantidas estritamente configuráveis e pendentes de confirmação final do PO (nenhuma regra inventada ou hardcoded).
