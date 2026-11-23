# Estado do Projecto — Não Te Errites

- **Versão:** `0.5.0`
- **Fases Concluídas e Aprovadas:** `Fase 0` (Descoberta e Validação) · `Fase 1` (Design e Prototipagem) · `Fase 2` (Fundação Técnica)
- **Fase Actual:** `Fase 3 — Motor de Jogo (Estrutura Técnica Configurável)` (**ENTREGÁVEIS PRONTOS PARA APROVAÇÃO DO PO**)
- **Última Actualização:** 2026-11-22
- **Regra de Gate Activa:** Cada fase só avança para a etapa seguinte após aprovação formal dos seus entregáveis demonstráveis pelo Product Owner.

---

## 1. Painel de Fases (Roadmap V1.0)

| Fase | Nome | Estado | Responsáveis | Gate de Saída |
| :--- | :--- | :--- | :--- | :--- |
| **Fase 0** | Descoberta e Validação | **Concluída e Aprovada** | Coordenador, Agente 01, PO | Tabuleiro oficial (80 casas — Anti-horário), modelo P2P e base de produto aprovados |
| **Fase 1** | Design e Prototipagem | **Concluída e Aprovada** | Agente 05 (UI/UX), PO | `DESIGN_SYSTEM.md`, `USER_FLOWS.md` e protótipo clicável aprovados |
| **Fase 2** | Fundação Técnica | **Concluída e Aprovada** | Agente 02, Agente 03, Agente 06, Agente 08 | Backend NestJS, migração PostgreSQL MVP, Docker/CI, App Flutter e APK compilado |
| **Fase 3** | Motor de Jogo | **Aguardando Aprovação do PO** | Agente 04 (Game Engine), Agente 07 | Motor puro server-authoritative (80 casas anti-horário + corredores `1..9`) com `RuleSetConfig` configurável (regras `R-06..R-20` bloqueadas para produção até aprovação PO), CSPRNG, replay determinístico, 17 testes verdes e APK actualizado |
| **Fase 4** | Multiplayer | **Próxima (após aprovação da Fase 3 + regras PO)** | Agente 02, Agente 03, Agente 07 | Salas privadas 2J/4J, convites, matchmaking P2P, WS em tempo real, reconexão |
| **Fase 5** | Administração | Após Fase 4 | Agente 02, Web Admin | Dashboard, contas, partidas/replay, denúncias, logs de auditoria, métricas |
| **Fase 6** | Testes e Piloto | Após Fase 5 | Agente 07 (QA/Seg), Agente 08 | Testes funcionais, carga, segurança, matriz Android, piloto com jogadores |
| **Fase 7** | Componente Financeira | **SUSPENSA / CONDICIONADA** | Jurídico + ISJ + Equipa Técnica | **Parecer jurídico favorável + licenciamento Lei n.º 17/24 e ISJ** |
| **Fase 8** | Lançamento (MVP) | Após Fase 6 + `PO-009` | Agente 08, PO | Produção, Google Play, privacidade, termos, monitorização, suporte |

---

## 2. Entregáveis Demonstráveis da Fase 3 (Prontos para Validação)

| Entregável | Localização | Verificação |
| :--- | :--- | :--- |
| Topologia & Cálculo Anti-horário (80 casas + corredores `1..9`) | [`backend/src/game-engine/path-calculator.ts`](./backend/src/game-engine/path-calculator.ts) | 4 jogadores validados (passo `0` = `F`, passo `75` = `FICHA`, `76..84` = `1..9`, `85` = `META`) |
| Configuração Parametrizada + Gate PO (`ADR-008`) | [`backend/src/game-engine/rules.config.ts`](./backend/src/game-engine/rules.config.ts) | Bloqueia produção enquanto `PENDING_PO_APPROVAL` |
| Aleatoriedade Segura Server-Side (`crypto.randomInt`) | [`backend/src/game-engine/rng.ts`](./backend/src/game-engine/rng.ts) | Sem `Math.random()`, verificado em testes |
| Máquina de Estados Pura + Replay Determinístico | [`backend/src/game-engine/engine.ts`](./backend/src/game-engine/engine.ts) | 40 partidas completas aleatórias + replay 100% idêntico |
| Endpoint de Inspecção de Regras (`GET /api/v1/engine/status`) | [`backend/src/game-engine/game-engine.controller.ts`](./backend/src/game-engine/game-engine.controller.ts) | **17/17 testes Jest verdes** |
| App Flutter + APK Release com Simulador de Volta (80 Casas) | [`mobile/lib/features/game/game_screen.dart`](./mobile/lib/features/game/game_screen.dart) | `flutter analyze`, `flutter test`, `app-release.apk` |
