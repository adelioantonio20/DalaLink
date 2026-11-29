# Não Te Errites

Plataforma digital multiplayer (Android-first, preparada para iOS) que transporta para o ambiente online o tradicional jogo angolano **«Não Te Errites»**, com partidas P2P de **2 ou 4 jogadores**, salas privadas, matchmaking, histórico, classificação e painel administrativo.

> [!IMPORTANT]
> **Princípio de Desenvolvimento (MVP sem dinheiro real):**
> Construir primeiro um jogo online completo, justo, seguro e fiável **sem dinheiro real**. A componente financeira (carteira, depósitos, levantamentos, apostas e prémios) está **estritamente bloqueada e desactivada** até existir validação jurídica formal e licenciamento aplicável em Angola (Lei n.º 17/24, regulamentação complementar de 2026 e Instituto de Supervisão de Jogos).

---

## Decisões Iniciais Estabelecidas

| Dimensão | Decisão |
| :--- | :--- |
| **Plataforma inicial** | Android (Flutter / Dart), com arquitectura preparada para iOS |
| **Mercado inicial** | Angola (operação inicialmente nacional, PT, números `+244`, optimizado para redes móveis variáveis e equipamentos Android de entrada/intermédios) |
| **Modalidade** | Multiplayer P2P — 2 ou 4 jogadores (salas privadas e partidas públicas/matchmaking) |
| **Modelo de jogo** | Tradicional com melhorias digitais (autoridade 100% no servidor) |
| **Componente financeira** | Fase 7 condicionada — **proibida no MVP** (nem sequer simulada) |

---

## Stack Tecnológica Planeada

- **Mobile:** Flutter / Dart (Android-first, iOS-ready)
- **Backend & Game Engine:** Node.js + NestJS + TypeScript (arquitectura *server-authoritative*)
- **Tempo Real:** WebSockets (com sincronização de estado e reconexão automática)
- **Base de Dados Relacional:** PostgreSQL
- **Cache, Estado Temporário & Filas:** Redis
- **Painel Administrativo:** Aplicação web (TypeScript)
- **Infraestrutura:** Docker, CI/CD, ambientes separados (`dev`, `staging`, `production`)

---

## Mapa de Documentação Obrigatória

Toda a equipa (Product Owner e agentes Gemini / Antigravity) deve manter e consultar esta documentação como fonte única de verdade:

| Documento | Finalidade | Estado |
| :--- | :--- | :--- |
| [`GOVERNANCE.md`](./GOVERNANCE.md) | Regras de governação, princípios de engenharia e orquestração dos 8 agentes | Activo |
| [`docs/PRD.md`](./docs/PRD.md) | Documento-mestre de Requisitos do Produto (PRD V1.0) | V1.0 (Aprovado) |
| [`docs/BOARD_SPEC.json`](./docs/BOARD_SPEC.json) | Especificação exacta em JSON do tabuleiro tradicional (80 casas — Anti-horário) | **Aprovado pelo PO** |
| [`docs/GAME_RULES.md`](./docs/GAME_RULES.md) | Tabuleiro oficial aprovado + matriz de regras configuráveis (`R-06..R-20`) | Tabuleiro Aprovado / Regras Configuráveis |
| [`docs/DESIGN_SYSTEM.md`](./docs/DESIGN_SYSTEM.md) | Identidade visual, tokens de cor/tipografia e ergonomia Android/Flutter | **Fase 1 (Aguardando Aprovação)** |
| [`docs/USER_FLOWS.md`](./docs/USER_FLOWS.md) | Fluxos de utilização e wireframes funcionais do MVP | **Fase 1 (Aguardando Aprovação)** |
| [`docs/ARCHITECTURE.md`](./docs/ARCHITECTURE.md) | Arquitectura do sistema, módulos, contratos e fronteiras técnicas | V1.0 |
| [`docs/DATABASE_SCHEMA.md`](./docs/DATABASE_SCHEMA.md) | Modelo de dados PostgreSQL, keyspace Redis e isolamento da Fase 7 | V1.0 |
| [`docs/API_DOCUMENTATION.md`](./docs/API_DOCUMENTATION.md) | Contratos REST e protocolo WebSocket em tempo real | V1.0 |
| [`docs/SECURITY.md`](./docs/SECURITY.md) | Modelo de ameaças, prevenção de fraude, RNG server-side e privacidade | V1.0 |
| [`docs/TESTING_STRATEGY.md`](./docs/TESTING_STRATEGY.md) | Estratégia de testes automatizados, carga, rede instável e aceitação MVP | V1.0 |
| [`docs/DEPLOYMENT.md`](./docs/DEPLOYMENT.md) | Ambientes, Docker, CI/CD, backups, monitorização e publicação Google Play | V1.0 |
| [`docs/LEGAL_COMPLIANCE_AO.md`](./docs/LEGAL_COMPLIANCE_AO.md) | Enquadramento regulatório em Angola (Lei n.º 17/24, ISJ, bloqueio Fase 7) | Activo |
| [`DECISIONS.md`](./DECISIONS.md) | Registo de ADRs (`ADR-001..008`) e decisões do Product Owner | Activo |
| [`PROJECT_STATUS.md`](./PROJECT_STATUS.md) | Estado das Fases 0–8, entregáveis e gates de aprovação | Activo |
| [`CHANGELOG.md`](./CHANGELOG.md) | Registo cronológico de alterações do projecto | Activo |

---

## Estrutura Alvo do Repositório (Monorepo)

```text
.
├── docs/                  # Especificações técnicas, PRD, tabuleiro oficial, design system e compliance
├── backend/               # (Fase 2+) API NestJS, WebSockets e Motor de Jogo configurável
├── mobile/                # (Fase 2+) Aplicação Flutter (Android-first, iOS-ready)
├── admin/                 # (Fase 5+) Painel Web Administrativo
├── infra/                 # (Fase 2+) Docker Compose, CI/CD, scripts de deploy e monitorização
├── GOVERNANCE.md          # Carta de governação e orquestração de agentes IA
├── DECISIONS.md           # ADRs e decisões do Product Owner
├── PROJECT_STATUS.md      # Acompanhamento de fases e gates
├── CHANGELOG.md           # Histórico de alterações
└── README.md              # Este ficheiro
```

---

## Estado Actual

- **Fase 0 — Descoberta e Validação:** Concluída e aprovada (`BOARD_SPEC.json` — 80 casas anti-horário).
- **Fase 1 — Design e Prototipagem:** Concluída e aprovada (`DESIGN_SYSTEM.md`, `USER_FLOWS.md`, protótipo navegável).
- **Fase 2 — Fundação Técnica:** Concluída e aprovada (`infra/`, `backend/`, migração PostgreSQL MVP, `mobile/` Flutter Android/iOS).
- **Fase 3 — Motor de Jogo:** Concluída e aprovada (`backend/src/game-engine/` configurável com gate `ADR-008`).
- **Fase 4 — Multiplayer:** Concluída e aprovada (salas 2J/4J, matchmaking automático, WebSockets `/ws/game`, reconexão `RF10`, histórico/ranking).
- **Fase 5 — Administração:** Entregáveis concluídos (`admin/`, APIs RBAC `/api/v1/admin/*`, denúncias, auditoria append-only, replay determinístico, 22/22 testes verdes, APK `v0.7.0` e [`Manual_Instalacao_Nao_Te_Errites_Android.pdf`](./docs/Manual_Instalacao_Nao_Te_Errites_Android.pdf) no Google Drive), **aguardando aprovação do Product Owner** para avançar para a **Fase 6 (Testes e Piloto)**.

---

## Como Executar Localmente (Desenvolvimento)

```bash
# 1. Subir PostgreSQL 16 (com migração 001 automática) e Redis 7
docker compose -f infra/docker-compose.yml up -d

# 2. Backend NestJS (API + WebSockets)
cd backend
npm install
npm run typecheck && npm test
npm run start:dev

# 3. Aplicação Mobile Flutter (Android-first)
cd mobile
flutter pub get
flutter analyze && flutter test
flutter build apk --release
```
