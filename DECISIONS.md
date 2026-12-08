# Registo de Decisões (ADRs e Decisões de Produto)

Este documento regista as **Decisões de Arquitectura (ADRs)**, as **Decisões de Produto do Product Owner (PO)** e as **Decisões Técnicas** do projecto **Não Te Errites**.

---

## 1. Decisões de Arquitectura e Produto Aprovadas (ADRs)

### ADR-001 — Plataforma Mobile Android-First com Flutter
- **Estado:** Aprovado
- **Decisão:** Aplicação mobile em **Flutter / Dart**, lançamento inicial para **Android**, preparada para **iOS**.

### ADR-002 — Mercado Inicial Nacional (Angola)
- **Estado:** Aprovado
- **Decisão:** Experiência desenhada para **Angola** (língua portuguesa, números `+244`, optimização para conectividade móvel variável e equipamentos Android de entrada/intermédios, moeda `AOA` apenas se/quando legalmente aplicável na Fase 7).

### ADR-003 — Arquitectura Server-Authoritative (Node.js / NestJS / TypeScript)
- **Estado:** Aprovado
- **Decisão:** O servidor é a autoridade final sobre estado da partida, turnos, dados (`crypto.randomInt`) e validação de movimentos.

### ADR-004 — Persistência PostgreSQL + Redis + Tempo Real via WebSockets
- **Estado:** Aprovado
- **Decisão:** **PostgreSQL** como fonte persistente de verdade, **Redis** para salas, sessões, filas de matchmaking e coordenação em tempo real, e **WebSockets** para sincronização bidireccional.

### ADR-005 — Separação Estrita entre MVP (Sem Dinheiro Real) e Fase 7 (Financeiro Condicionado)
- **Estado:** Aprovado
- **Decisão:** MVP 100% sem dinheiro real e sem simulação financeira. Fase 7 bloqueada até parecer jurídico favorável e licenciamento aplicável (Lei n.º 17/24, Instrutivo n.º 2/26, ISJ).

### ADR-006 — Tabuleiro Tradicional Angolano de 80 Casas — Disposição Original (Anti-horário)
- **Estado:** **Aprovado pelo Product Owner (2026-11-22)**
- **Decisão:** Adoptar rigorosamente o tabuleiro da imagem de referência na sua **Disposição Original (Anti-horário)**: **80 casas no percurso principal**, **4 corredores finais individuais de 9 casas (`1` a `9`, sem números romanos)**, **4 áreas limpas em Azul, Vermelho, Verde e Roxo** (sem escudos de clubes/terceiros), **4 peças por jogador (16 total)**, **8 casas `F`**, **4 casas `FICHA`** e **área central `META`**. Especificação técnica em [`docs/BOARD_SPEC.json`](./docs/BOARD_SPEC.json).

### ADR-007 — Modelo de Intermediação Tecnológica P2P
- **Estado:** **Aprovado pelo Product Owner (2026-11-22)**
- **Decisão:** O **Não Te Errites** opera sob o modelo de **intermediação tecnológica P2P**, conectando jogadores e disponibilizando a infraestrutura técnica de partidas online, sem operar apostas nem movimentação de dinheiro real até validação jurídica e regulatória em Angola.

### ADR-008 — Motor de Jogo Configurável (Regras Tradicionais Pendentes de Confirmação)
- **Estado:** **Aprovado pelo Product Owner (2026-11-22)**
- **Decisão:** Na Fase 3, o Motor de Jogo será construído com arquitectura modular e `RuleSetConfig` totalmente parametrizado, mantendo todas as regras tradicionais ainda não confirmadas (saída da base/FICHA, capturas, jogadas extras, bloqueios, penalizações) **configuráveis e pendentes de confirmação final do PO**, sem hardcoding nem suposição definitiva.

---

## 2. Estado das Questões de Produto (PRD Secção 15)

| ID | Questão (PRD Secção 15) | Estado | Posição Actual |
| :--- | :--- | :--- | :--- |
| **PO-001** | Regras tradicionais exactas do *Não Te Errites* | **Aprovado (2026-12-08)** | Regras oficiais `v1.0.0-official-po` congeladas em [`docs/GAME_RULES.md`](./docs/GAME_RULES.md) (80 casas anti-horário, 1 dado, sai com `6`, jogada extra `6`/captura/`META`, 3×6 perde vez, `F`/`FICHA` seguras, 2 peças iguais protegidas sem bloqueio, entrada livre no corredor `1..9`, chegada exacta na `META`). |
| **PO-002** | Diferenças entre 2 e 4 jogadores | **Aprovado (2026-12-08)** | **2J:** Azul vs Verde (cantos opostos). **4J:** Azul → Roxo → Verde → Vermelho (anti-horário), termina no 1.º vencedor com pódio 2.º–4.º por progresso. |
| **PO-003** | Condições de entrada, saída e vitória | **Aprovado (2026-12-08)** | Saída da base com `6`, captura opcional regressa à base, vitória com 4 peças na `META` por lançamento exacto. |
| **PO-004** | Jogar gratuitamente contra amigos | **Aprovado (Base)** | Gratuito no MVP e mantido no modelo comunitário. |
| **PO-005** | Partidas públicas e privadas no MVP | **Aprovado (Base)** | Ambos incluídos no MVP + modos **vs IA (Bots)** e **Passa-e-Joga Local**. |
| **PO-006** | Chat livre vs reacções/mensagens rápidas | **Aprovado (Base)** | Mensagens rápidas predefinidas + emojis/reacções no MVP (sem chat de texto livre). |
| **PO-007** | Desistências, timeouts e desconexões | **Aprovado (Base)** | Turno 25s, 3 timeouts = eliminação, janela de reconexão 90s; 2J vitória imediata por desistência, 4J continua entre restantes. |
| **PO-008** | Identidade visual da marca | **Fase 1 em Aprovação** | Design System moderno-tradicional angolano baseado nas 4 cores oficiais do tabuleiro (entregue em [`docs/DESIGN_SYSTEM.md`](./docs/DESIGN_SYSTEM.md) e protótipo navegável). |
| **PO-009** | Entidade jurídica responsável | **ABERTO (PO / JURÍDICO)** | Pendente de definição antes da publicação na Google Play (Fase 8) e obrigatório para Fase 7. |
| **PO-010** | Enquadramento legal da modalidade com dinheiro real | **BLOQUEADO (FASE 7)** | Requer parecer jurídico e esclarecimento/licenciamento junto do **ISJ** (Lei n.º 17/24 e Instrutivo n.º 2/26). |

---

## 3. Decisões Técnicas Aprovadas (Proposta Base Aceite para Fase 2)

| ID | Tópico | Decisão Base | Estado |
| :--- | :--- | :--- | :--- |
| **TECH-001** | Fornecedor SMS/OTP (`+244`) | Interface `SmsProvider` plugável (`ConsoleMock` em `dev`; Infobip / Africa's Talking / gateway local em `staging`/`prod`) | Aprovado (Base) |
| **TECH-002** | Gestão de estado Flutter | **Riverpod** | Aprovado (Base) |
| **TECH-003** | Protocolo WebSocket | **Socket.IO (NestJS Gateway)** + Redis Adapter | Aprovado (Base) |
| **TECH-004** | Stack Painel Administrativo | **Next.js (React + TypeScript + Tailwind)** | Aprovado (Base) |
| **TECH-005** | Região Cloud | Primária `af-south-1` (ou `eu-west-1` após medição real de latência em Angola na fase `staging`) | Aprovado (Base) |
