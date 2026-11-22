# Documentação de API e Protocolo WebSocket — Não Te Errites

| Campo | Valor |
| :--- | :--- |
| **Versão** | 0.1.0 (Contrato Inicial — Fase 0) |
| **Base REST** | `/api/v1` |
| **Endpoint WebSocket** | `wss://<host>/ws/game` |
| **Estado** | Rascunho para congelamento antes da Fase 2/4 |

---

## 1. Convenções Gerais (REST)

- **Formato:** JSON (`Content-Type: application/json; charset=utf-8`).
- **Autenticação:** `Authorization: Bearer <access_token>` (JWT de curta duração, ex.: 15 min) + refresh token rotativo guardado em armazenamento seguro no dispositivo.
- **Telefones:** Sempre em formato E.164 angolano (`+2449XXXXXXXX`).
- **Envelope de Erro Padronizado:**
```json
{
  "error": {
    "code": "ROOM_FULL",
    "message": "A sala seleccionada já atingiu o número máximo de jogadores.",
    "details": {},
    "traceId": "0193..."
  }
}
```
- **Idempotência:** Pedidos de mutação críticos aceitam cabeçalho `Idempotency-Key`.

---

## 2. Endpoints REST (MVP)

### 2.1. Autenticação (`RF01`, `RF02`)
| Método | Rota | Descrição |
| :--- | :--- | :--- |
| `POST` | `/api/v1/auth/otp/request` | Solicita envio de código OTP para telefone `+244` (com rate limit) |
| `POST` | `/api/v1/auth/otp/verify` | Valida OTP, cria conta se nova e devolve `accessToken` + `refreshToken` |
| `POST` | `/api/v1/auth/refresh` | Renova par de tokens com rotação segura |
| `POST` | `/api/v1/auth/logout` | Revoga a sessão actual |
| `GET` | `/api/v1/auth/sessions` | Lista sessões activas do utilizador |
| `DELETE` | `/api/v1/auth/sessions/:sessionId` | Termina uma sessão específica |

### 2.2. Perfil, Bloqueios e Denúncias (`RF03`, `3.1`)
| Método | Rota | Descrição |
| :--- | :--- | :--- |
| `GET` | `/api/v1/users/me` | Obtém perfil, estatísticas e partida activa (para reconexão imediata) |
| `PATCH` | `/api/v1/users/me` | Actualiza `username` e preferências |
| `POST` | `/api/v1/users/me/avatar` | Carrega/actualiza fotografia de perfil (validada e redimensionada) |
| `POST` | `/api/v1/users/:userId/block` | Bloqueia outro utilizador |
| `DELETE` | `/api/v1/users/:userId/block` | Desbloqueia utilizador |
| `POST` | `/api/v1/reports` | Submete denúncia contra jogador ou partida |

### 2.3. Salas de Jogo (`RF04`, `RF05`)
| Método | Rota | Descrição |
| :--- | :--- | :--- |
| `POST` | `/api/v1/rooms` | Cria sala privada (`mode: TWO_PLAYERS | FOUR_PLAYERS`), devolve `roomCode` e `inviteUrl` |
| `GET` | `/api/v1/rooms/:roomCode` | Consulta detalhes públicos da sala antes de entrar |
| `POST` | `/api/v1/rooms/:roomCode/join` | Entra numa sala privada válida |
| `POST` | `/api/v1/rooms/:roomCode/leave` | Sai da sala antes do início da partida |
| `POST` | `/api/v1/rooms/:roomCode/cancel` | Anfitrião cancela sala antes do início |

### 2.4. Matchmaking (`3.4`, `RF06`, `RF07`)
| Método | Rota | Descrição |
| :--- | :--- | :--- |
| `POST` | `/api/v1/matchmaking/join` | Entra na fila pública (`mode: TWO_PLAYERS | FOUR_PLAYERS`) |
| `DELETE` | `/api/v1/matchmaking/leave` | Sai da fila de espera |
| `GET` | `/api/v1/matchmaking/status` | Consulta estado actual na fila |

### 2.5. Partidas, Histórico e Classificação (`RF11`, `RF12`)
| Método | Rota | Descrição |
| :--- | :--- | :--- |
| `GET` | `/api/v1/games/history` | Lista paginada das partidas concluídas do utilizador |
| `GET` | `/api/v1/games/:gameId` | Resumo e resultado oficial de uma partida |
| `GET` | `/api/v1/games/:gameId/events` | Timeline de movimentos/eventos para consulta |
| `GET` | `/api/v1/leaderboard` | Classificação geral paginada (com posição do utilizador actual) |

### 2.6. Painel Administrativo (`RF14`)
Prefixo `/api/v1/admin` protegido por JWT de administrador + RBAC:
- `POST /api/v1/admin/auth/login`
- `GET /api/v1/admin/metrics/overview`
- `GET /api/v1/admin/users` | `PATCH /api/v1/admin/users/:id/status`
- `GET /api/v1/admin/games` | `GET /api/v1/admin/games/:id/replay`
- `GET /api/v1/admin/reports` | `PATCH /api/v1/admin/reports/:id`
- `GET /api/v1/admin/audit-logs`

---

## 3. Protocolo WebSocket em Tempo Real (`RF08`, `RF09`, `RF10`)

### 3.1. Ligação e Autenticação
- Ligação sobre **WSS (TLS)** com `accessToken` enviado no handshake (`auth.token`, nunca em URL query string para evitar fugas em logs).
- O servidor valida o JWT, associa o `userId` ao socket e verifica se o utilizador pertence a alguma sala ou partida activa.

### 3.2. Eventos Cliente → Servidor (Apenas Intenções)

| Evento | Payload Exemplo | Validação Obrigatória no Servidor |
| :--- | :--- | :--- |
| `room:join` | `{ "roomId": "uuid" }` | Utilizador pertence à sala |
| `room:ready` | `{ "roomId": "uuid", "ready": true }` | Sala em estado `WAITING` |
| `game:roll_dice` | `{ "gameId": "uuid", "expectedSeq": 12 }` | É o turno do utilizador e fase do turno é `AWAITING_ROLL` |
| `game:move_piece` | `{ "gameId": "uuid", "pieceIndex": 2, "expectedSeq": 13 }` | É o turno do utilizador, fase `AWAITING_MOVE`, `pieceIndex` está nos movimentos legais calculados |
| `game:reaction` | `{ "gameId": "uuid", "reactionCode": "CLAP" }` | Código permitido + rate limit anti-spam |
| `game:resign` | `{ "gameId": "uuid" }` | Utilizador activo na partida |
| `game:sync_request` | `{ "gameId": "uuid", "lastSeenSeq": 10 }` | Utilizador participante na partida |
| `ping` | `{ "clientTs": 1732270000000 }` | Responde com `pong` + `serverTs` |

> [!IMPORTANT]
> O protocolo **nunca** aceita do cliente valores de dado (`diceValue`), posições de destino (`toPosition`), capturas ou declarações de vitória.

### 3.3. Eventos Servidor → Cliente (Estado Autoritativo)

| Evento | Payload Essencial |
| :--- | :--- |
| `room:state` | Jogadores na sala, cores, estado `ready`, estado da sala |
| `room:countdown` | `{ "roomId", "secondsRemaining", "serverTimeUtc" }` |
| `game:started` | Snapshot inicial completo (`seq: 1`, tabuleiro, peças, ordem de turnos, `turnDeadlineUtc`) |
| `game:state_snapshot` | Snapshot completo actualizado (usado em reconexão ou dessincronização) |
| `game:dice_rolled` | `{ "gameId", "seq", "playerId", "diceValue", "legalPieceIndexes", "autoPassed", "turnDeadlineUtc" }` |
| `game:move_applied` | `{ "gameId", "seq", "playerId", "pieceIndex", "path", "captured", "nextTurnPlayerId", "turnPhase", "turnDeadlineUtc" }` |
| `game:player_disconnected` | `{ "gameId", "playerId", "reconnectDeadlineUtc" }` |
| `game:player_reconnected` | `{ "gameId", "playerId" }` |
| `game:finished` | `{ "gameId", "seq", "winnerUserId", "endReason", "placements" }` |
| `game:error` | `{ "code", "message", "expectedSeq" }` |

### 3.4. Fluxo de Reconexão Automática (`RF10`)

```mermaid
sequenceDiagram
    participant APP as App Flutter
    participant WS as Servidor WebSocket
    participant RD as Redis (game:state)

    Note over APP: Rede móvel cai durante a partida
    WS-->>WS: Detecta perda de heartbeat -> marca DISCONNECTED
    WS-->>WS: Inicia janela de reconexão (PO-007)
    Note over APP: Rede móvel volta
    APP->>WS: Reconecta WSS com JWT
    APP->>WS: game:sync_request { gameId, lastSeenSeq }
    WS->>RD: Lê estado autoritativo actual
    WS-->>APP: game:state_snapshot { fullState, currentSeq, turnDeadlineUtc }
    WS-->>WS: Marca CONNECTED e notifica adversários
```
