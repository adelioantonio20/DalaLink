# Arquitectura do Sistema — Não Te Errites

| Campo | Valor |
| :--- | :--- |
| **Versão** | 0.1.0 (Rascunho Fase 0) |
| **Responsável** | Agente 01 (Arquitectura) + Agente Coordenador |
| **Estado** | Em revisão para congelamento no fecho da Fase 0 |

---

## 1. Visão Geral da Arquitectura

O **Não Te Errites** adopta uma arquitectura **modular server-authoritative**, desenhada para:
- **Integridade absoluta de jogo:** O servidor decide dados, turnos, legalidade de jogadas e resultados.
- **Baixo consumo de dados e resiliência:** Optimizada para redes móveis 3G/4G instáveis em Angola e dispositivos Android de gama de entrada e intermédia.
- **Escalabilidade horizontal progressiva:** Backend stateless nas APIs REST e stateful coordenado via Redis Pub/Sub nos WebSockets.
- **Isolamento rigoroso da Fase 7:** Nenhuma lógica financeira entra no núcleo do MVP; a futura componente financeira fica reservada a um contexto delimitado independente e desactivado.

```mermaid
flowchart LR
    subgraph Clients["Clientes"]
        MOB["App Mobile Flutter (Android-first / iOS-ready)"]
        ADM["Painel Web Administrativo (TypeScript)"]
    end

    subgraph Edge["Borda & Segurança"]
        CDN["TLS 1.3 / Reverse Proxy / Rate Limit"]
    end

    subgraph Core["Backend NestJS (TypeScript)"]
        REST["REST API Modules (Auth, Users, Rooms, History, Admin)"]
        WS["WebSocket Gateway (/ws/game)"]
        MM["Matchmaking Worker"]
        ENGINE["Pure Game Engine (Server-Authoritative)"]
    end

    subgraph Data["Dados & Estado"]
        PG[("PostgreSQL (Fonte de Verdade Persistente)")]
        RD[("Redis (Salas, Filas, Sessões, Pub/Sub, Locks)")]
    end

    subgraph External["Serviços Externos"]
        SMS["Gateway SMS / OTP (+244 Angola)"]
        FCM["Firebase Cloud Messaging (Push)"]
        OBS["Logs / Métricas / Alertas"]
    end

    MOB <-->|HTTPS / WSS| CDN
    ADM <-->|HTTPS| CDN
    CDN <--> REST
    CDN <--> WS

    WS <--> ENGINE
    WS <--> RD
    REST <--> PG
    REST <--> RD
    MM <--> RD
    MM <--> PG
    ENGINE --> PG

    REST --> SMS
    REST --> FCM
    Core --> OBS
```

---

## 2. Arquitectura do Backend (NestJS — Monólito Modular)

Na fase MVP, adopta-se um **monólito modular** em NestJS/TypeScript (evitando a complexidade operacional prematura de microserviços), com fronteiras estritas entre módulos para permitir extração futura se a escala o exigir.

### 2.1. Módulos do Backend (`backend/src/`)

| Módulo | Responsabilidade | Agente Responsável |
| :--- | :--- | :--- |
| `auth/` | Registo/login por telefone `+244`, OTP, emissão/rotação de JWT + refresh tokens, gestão de sessões | Agente 02 |
| `users/` | Perfis, avatares, estatísticas, histórico pessoal, bloqueios e denúncias | Agente 02 |
| `rooms/` | Criação de salas privadas (código único + deep link), entrada/saída, estado `ready`, contagem regressiva | Agente 02 |
| `matchmaking/` | Filas de partidas públicas (2J / 4J), emparelhamento por tempo de espera e criação automática de sala | Agente 02 |
| `game-engine/` | **Módulo puro** sem dependência de HTTP/WS/DB: regras tradicionais, cálculo de jogadas válidas, transições de estado, detecção de vitória | Agente 04 |
| `game-runtime/` | Orquestração da partida activa, CSPRNG (`crypto.randomInt`), temporizadores de turno/reconexão, locks distribuídos em Redis, persistência de eventos | Agente 02 + Agente 04 |
| `realtime/` | WebSocket Gateway, autenticação de sockets, salas WS, broadcast de deltas, reconciliação de snapshots | Agente 02 |
| `rankings/` | Classificação geral e métricas agregadas de desempenho | Agente 02 |
| `notifications/` | Notificações in-app e push (FCM) para convites e aviso de turno | Agente 02 |
| `admin/` | Endpoints protegidos por RBAC para supervisão de contas, partidas, denúncias e auditoria | Agente 02 |
| `audit/` | Registo append-only de acções críticas de utilizadores e administradores | Agente 02 + Agente 07 |

> [!WARNING]
> **Fronteira da Fase 7 (Financeiro):** Não existe módulo `wallet/`, `betting/` ou `payouts/` no repositório do MVP. Qualquer especificação futura viverá num contexto delimitado próprio com banco/ledger segregado, somente após desbloqueio jurídico (ver [`LEGAL_COMPLIANCE_AO.md`](./LEGAL_COMPLIANCE_AO.md)).

---

## 3. Fluxo Autoritative de uma Jogada (Server-Authoritative Loop)

```mermaid
sequenceDiagram
    participant C1 as Cliente (Jogador da Vez)
    participant WS as WebSocket Gateway
    participant LOCK as Redis Lock (game:{id})
    participant ENG as Game Engine (Servidor)
    participant DB as PostgreSQL (game_events)
    participant C2 as Outros Jogadores

    C1->>WS: game:roll_dice { gameId, clientSeq }
    WS->>LOCK: Acquire lock (curto TTL)
    WS->>ENG: validateTurn(state, userId)
    ENG->>ENG: dice = crypto.randomInt(1, 7)
    ENG->>ENG: legalMoves = computeLegalMoves(state, dice)
    ENG->>DB: Append GameEvent(DICE_ROLLED, seq+1, payload)
    WS-->>C1: game:dice_rolled { seq, dice, legalMoves, turnDeadline }
    WS-->>C2: game:dice_rolled { seq, dice, playerId, turnDeadline }
    WS->>LOCK: Release lock

    C1->>WS: game:move_piece { gameId, pieceId, expectedSeq }
    WS->>LOCK: Acquire lock
    WS->>ENG: applyMove(state, userId, pieceId)
    ENG->>DB: Append GameMove & GameEvent(PIECE_MOVED, seq+2)
    WS-->>C1: game:move_applied { seq, delta, nextTurn }
    WS-->>C2: game:move_applied { seq, delta, nextTurn }
    WS->>LOCK: Release lock
```

### Garantias de Integridade
- **Idempotência e controlo de concorrência:** Cada mutação usa um lock por partida no Redis + número de sequência (`seq`) monotónico. Pedidos duplicados ou fora de sequência são rejeitados sem corromper o estado.
- **Reconstrução determinística:** O estado vivo fica em Redis para baixa latência e cada evento relevante é gravado de forma durável em `game_events` no PostgreSQL. Em caso de reinício de processo, a partida é restaurada do último snapshot/eventos.

---

## 4. Resiliência para Conectividade Móvel em Angola

1. **Payloads compactos:** Mensagens WebSocket enviam apenas deltas mínimos após o snapshot inicial, reduzindo consumo de megabytes em redes 3G/4G.
2. **Heartbeat adaptativo:** Ping/pong leve a cada 15–20s para detectar quedas silenciosas de operadora móvel.
3. **Reconexão automática com resincronização:** Ao recuperar rede, a app Flutter reconecta o socket com backoff exponencial, envia `game:sync_request { lastSeenSeq }` e recebe o snapshot completo actualizado se houver desfasamento.
4. **Temporizadores no servidor:** Todos os timers de turno e janelas de desconexão correm no servidor (nunca no relógio do telemóvel), enviando `serverTimeUtc` e `deadlineUtc` ao cliente.

---

## 5. Arquitectura da Aplicação Mobile (Flutter — Android-First, iOS-Ready)

### Estrutura Feature-First (`mobile/lib/`)
```text
mobile/lib/
├── core/
│   ├── config/          # Ambientes (dev/staging/prod), feature flags
│   ├── network/         # Cliente HTTP (Dio + refresh interceptor) e cliente WebSocket resiliente
│   ├── storage/         # Secure storage para tokens, cache leve local
│   ├── theme/           # Design System, tipografia, cores, acessibilidade
│   └── l10n/            # Localização PT-AO
├── features/
│   ├── auth/            # Login telefone +244, ecrã OTP, recuperação
│   ├── lobby/           # Ecrã principal, atalhos, convites deep link
│   ├── rooms/           # Criar sala, entrar por código, sala de espera, countdown
│   ├── matchmaking/     # Pesquisa de adversários 2J/4J
│   ├── game/            # Tabuleiro interactivo, animações de peças/dado, reacções, reconexão
│   ├── history/         # Histórico de partidas e detalhes de resultados
│   ├── leaderboard/     # Classificação geral
│   └── profile/         # Perfil, estatísticas, definições, bloqueio/denúncia
└── main.dart
```

### Requisitos Técnicos para Android de Entrada/Intermédio
- Alvo mínimo Android: **API 23 (Android 6.0)** ou superior (a validar com telemetria alvo em Angola).
- Renderização eficiente do tabuleiro (`CustomPainter` / widgets leves com `RepaintBoundary`) para manter 60fps mesmo em dispositivos de 2 GB de RAM.
- Recursos gráficos optimizados (SVG/WebP) para manter o APK/AAB leve (< 30 MB no MVP).
- Suporte a deep links (`Android App Links`) para convites directos para salas privadas.

---

## 6. Arquitectura do Painel Administrativo (`admin/`)

Aplicação web separada que consome exclusivamente `/api/v1/admin/*` com autenticação independente (`admin_users`), controlo de permissões (RBAC: `SUPER_ADMIN`, `MODERATOR`, `SUPPORT`), registo obrigatório em `audit_logs` e ferramentas de visualização de partidas (timeline de `game_events`) para análise de denúncias.
