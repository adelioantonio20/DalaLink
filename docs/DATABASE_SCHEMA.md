# Esquema de Base de Dados — Não Te Errites

| Campo | Valor |
| :--- | :--- |
| **Versão** | 0.1.0 (Rascunho Fase 0) |
| **Motor Relacional** | PostgreSQL 16+ |
| **Cache / Tempo Real** | Redis 7+ |
| **Responsável** | Agente 06 (Database) + Agente 01 (Arquitectura) |

---

## 1. Diagrama Entidade-Relacionamento (MVP — Sem Dinheiro Real)

```mermaid
erDiagram
    users ||--|| user_profiles : "has"
    users ||--o{ user_sessions : "has"
    users ||--o{ game_rooms : "creates"
    users ||--o{ game_players : "joins"
    users ||--o{ notifications : "receives"
    users ||--o{ reports : "submits"
    game_rooms ||--o{ games : "hosts"
    games ||--o{ game_players : "includes"
    games ||--o{ game_moves : "records"
    games ||--o{ game_events : "logs"
    games ||--|| game_results : "produces"
    admin_users ||--o{ audit_logs : "performs"
```

---

## 2. Entidades Relacionais PostgreSQL (MVP)

Convenções obrigatórias:
- Chaves primárias: `UUID` (`gen_random_uuid()` ou UUIDv7 ordenável).
- Datas/horas: `TIMESTAMPTZ` sempre em UTC.
- Números de telefone: formato E.164 normalizado (ex.: `+2449XXXXXXXX`).
- Tabelas de auditoria e histórico de partida (`game_moves`, `game_events`, `audit_logs`): política **append-only** (sem `UPDATE` nem `DELETE` em operação normal).

### 2.1. `users`
Contas principais de jogadores.
- `id` (UUID, PK)
- `phone_e164` (VARCHAR(20), UNIQUE, NOT NULL)
- `phone_verified_at` (TIMESTAMPTZ, NULL)
- `status` (ENUM: `ACTIVE`, `SUSPENDED`, `BANNED`, `DELETED`, NOT NULL, DEFAULT `ACTIVE`)
- `last_login_at` (TIMESTAMPTZ, NULL)
- `created_at` (TIMESTAMPTZ, NOT NULL)
- `updated_at` (TIMESTAMPTZ, NOT NULL)

### 2.2. `user_profiles`
Informação pública e estatísticas resumidas do jogador.
- `user_id` (UUID, PK, FK -> `users.id`)
- `username` (VARCHAR(32), UNIQUE, NOT NULL)
- `avatar_url` (TEXT, NULL)
- `games_played` (INT, NOT NULL, DEFAULT 0)
- `games_won` (INT, NOT NULL, DEFAULT 0)
- `games_abandoned` (INT, NOT NULL, DEFAULT 0)
- `ranking_points` (INT, NOT NULL, DEFAULT 1000)
- `updated_at` (TIMESTAMPTZ, NOT NULL)

### 2.3. Tabelas Operacionais de Autenticação e Social (Suporte a RF01/RF02/3.1)
- **`otp_verifications`:** `id`, `phone_e164`, `code_hash` (nunca texto limpo), `purpose` (`LOGIN`, `RECOVERY`), `attempts`, `expires_at`, `consumed_at`, `created_at`.
- **`user_sessions`:** `id`, `user_id` (FK), `refresh_token_hash`, `device_info` (JSONB), `ip_address`, `revoked_at`, `expires_at`, `created_at`.
- **`user_blocks`:** `blocker_user_id` (FK), `blocked_user_id` (FK), `created_at` — PK composta `(blocker_user_id, blocked_user_id)`.

### 2.4. `game_rooms`
Salas privadas e públicas criadas para acolher partidas.
- `id` (UUID, PK)
- `room_code` (VARCHAR(10), UNIQUE, NOT NULL — código curto partilhável)
- `host_user_id` (UUID, FK -> `users.id`, NULL em salas geradas por matchmaking)
- `mode` (ENUM: `TWO_PLAYERS`, `FOUR_PLAYERS`, NOT NULL)
- `visibility` (ENUM: `PRIVATE`, `PUBLIC`, NOT NULL)
- `status` (ENUM: `WAITING`, `COUNTDOWN`, `IN_GAME`, `FINISHED`, `CANCELLED`, NOT NULL)
- `max_players` (SMALLINT, NOT NULL — `2` ou `4`)
- `config_json` (JSONB, NOT NULL — versão das regras e timers aplicados)
- `created_at` (TIMESTAMPTZ, NOT NULL)
- `closed_at` (TIMESTAMPTZ, NULL)

### 2.5. `games`
Instâncias de partidas executadas.
- `id` (UUID, PK)
- `room_id` (UUID, FK -> `game_rooms.id`, NOT NULL)
- `mode` (ENUM: `TWO_PLAYERS`, `FOUR_PLAYERS`, NOT NULL)
- `rules_version` (VARCHAR(16), NOT NULL — rastreabilidade da versão de `GAME_RULES.md`)
- `status` (ENUM: `IN_PROGRESS`, `COMPLETED`, `ABORTED`, NOT NULL)
- `current_seq` (INT, NOT NULL, DEFAULT 0)
- `started_at` (TIMESTAMPTZ, NOT NULL)
- `finished_at` (TIMESTAMPTZ, NULL)

### 2.6. `game_players`
Participação de cada utilizador numa sala/partida.
- `id` (UUID, PK)
- `room_id` (UUID, FK -> `game_rooms.id`, NOT NULL)
- `game_id` (UUID, FK -> `games.id`, NULL até início da partida)
- `user_id` (UUID, FK -> `users.id`, NOT NULL)
- `seat_index` (SMALLINT, NOT NULL — `0..3`)
- `color` (ENUM: `BLUE`, `RED`, `GREEN`, `PURPLE`, NOT NULL — cores oficiais do tabuleiro)
- `is_ready` (BOOLEAN, NOT NULL, DEFAULT false)
- `connection_status` (ENUM: `CONNECTED`, `DISCONNECTED`, `ABANDONED`, NOT NULL)
- `final_rank` (SMALLINT, NULL — `1`, `2`, `3`, `4`)
- `joined_at` (TIMESTAMPTZ, NOT NULL)
- `left_at` (TIMESTAMPTZ, NULL)
- *Índices/Restrições:* UNIQUE `(room_id, user_id)`, UNIQUE `(room_id, seat_index)`.

### 2.7. `game_moves` (Append-only)
Registo estruturado dos movimentos validados pelo servidor.
- `id` (UUID, PK)
- `game_id` (UUID, FK -> `games.id`, NOT NULL)
- `seq` (INT, NOT NULL)
- `user_id` (UUID, FK -> `users.id`, NOT NULL)
- `dice_value` (SMALLINT, NOT NULL)
- `piece_index` (SMALLINT, NULL se turno sem movimento legal)
- `from_position` (SMALLINT, NULL)
- `to_position` (SMALLINT, NULL)
- `captured_player_id` (UUID, NULL)
- `captured_piece_index` (SMALLINT, NULL)
- `created_at` (TIMESTAMPTZ, NOT NULL)
- *Restrição:* UNIQUE `(game_id, seq)`.

### 2.8. `game_events` (Append-only — Fonte de Auditoria e Replay)
Todos os acontecimentos relevantes da partida (`GAME_STARTED`, `DICE_ROLLED`, `PIECE_MOVED`, `PIECE_CAPTURED`, `TURN_TIMEOUT`, `PLAYER_DISCONNECTED`, `PLAYER_RECONNECTED`, `PLAYER_RESIGNED`, `GAME_FINISHED`).
- `id` (UUID, PK)
- `game_id` (UUID, FK -> `games.id`, NOT NULL)
- `seq` (INT, NOT NULL)
- `event_type` (VARCHAR(40), NOT NULL)
- `actor_user_id` (UUID, NULL)
- `payload_json` (JSONB, NOT NULL)
- `created_at` (TIMESTAMPTZ, NOT NULL)
- *Restrição:* UNIQUE `(game_id, seq)`.

### 2.9. `game_results`
Resultado oficial apurado exclusivamente pelo servidor.
- `game_id` (UUID, PK, FK -> `games.id`)
- `winner_user_id` (UUID, FK -> `users.id`, NULL se abortada sem vencedor)
- `end_reason` (ENUM: `NORMAL_WIN`, `FORFEIT`, `DISCONNECT_TIMEOUT`, `ADMIN_ABORT`, NOT NULL)
- `placements_json` (JSONB, NOT NULL — ordenação final de todos os jogadores)
- `duration_seconds` (INT, NOT NULL)
- `total_moves` (INT, NOT NULL)
- `computed_at` (TIMESTAMPTZ, NOT NULL)

### 2.10. `matchmaking_queue`
Registo persistente/auditável de entradas na fila (complementado pelo Redis para velocidade).
- `id` (UUID, PK)
- `user_id` (UUID, FK -> `users.id`, NOT NULL)
- `mode` (ENUM: `TWO_PLAYERS`, `FOUR_PLAYERS`, NOT NULL)
- `status` (ENUM: `SEARCHING`, `MATCHED`, `CANCELLED`, `EXPIRED`, NOT NULL)
- `matched_room_id` (UUID, FK -> `game_rooms.id`, NULL)
- `enqueued_at` (TIMESTAMPTZ, NOT NULL)
- `resolved_at` (TIMESTAMPTZ, NULL)

### 2.11. `notifications`
- `id` (UUID, PK)
- `user_id` (UUID, FK -> `users.id`, NOT NULL)
- `type` (VARCHAR(40), NOT NULL — `ROOM_INVITE`, `YOUR_TURN`, `SYSTEM`)
- `title` (VARCHAR(120), NOT NULL)
- `body` (TEXT, NOT NULL)
- `data_json` (JSONB, NULL)
- `read_at` (TIMESTAMPTZ, NULL)
- `created_at` (TIMESTAMPTZ, NOT NULL)

### 2.12. `reports`
Denúncias e reclamações de utilizadores.
- `id` (UUID, PK)
- `reporter_user_id` (UUID, FK -> `users.id`, NOT NULL)
- `reported_user_id` (UUID, FK -> `users.id`, NULL)
- `game_id` (UUID, FK -> `games.id`, NULL)
- `category` (ENUM: `CHEATING_SUSPICION`, `ABUSE`, `INTENTIONAL_ABANDON`, `BUG`, `OTHER`, NOT NULL)
- `description` (TEXT, NOT NULL)
- `status` (ENUM: `OPEN`, `IN_REVIEW`, `RESOLVED`, `DISMISSED`, NOT NULL, DEFAULT `OPEN`)
- `assigned_admin_id` (UUID, FK -> `admin_users.id`, NULL)
- `resolution_notes` (TEXT, NULL)
- `created_at` (TIMESTAMPTZ, NOT NULL)
- `updated_at` (TIMESTAMPTZ, NOT NULL)

### 2.13. `admin_users`
- `id` (UUID, PK)
- `email` (VARCHAR(160), UNIQUE, NOT NULL)
- `password_hash` (TEXT, NOT NULL — Argon2id)
- `full_name` (VARCHAR(120), NOT NULL)
- `role` (ENUM: `SUPER_ADMIN`, `MODERATOR`, `SUPPORT`, `AUDITOR`, NOT NULL)
- `is_active` (BOOLEAN, NOT NULL, DEFAULT true)
- `mfa_enabled` (BOOLEAN, NOT NULL, DEFAULT false)
- `created_at` (TIMESTAMPTZ, NOT NULL)

### 2.14. `audit_logs` (Append-only)
- `id` (UUID, PK)
- `actor_type` (ENUM: `ADMIN`, `USER`, `SYSTEM`, NOT NULL)
- `actor_id` (UUID, NULL)
- `action` (VARCHAR(80), NOT NULL)
- `target_type` (VARCHAR(40), NOT NULL)
- `target_id` (UUID, NULL)
- `metadata_json` (JSONB, NOT NULL)
- `ip_address` (INET, NULL)
- `created_at` (TIMESTAMPTZ, NOT NULL)

---

## 3. Modelação Redis (Estado Temporário e Tempo Real)

| Chave | Estrutura | TTL | Finalidade |
| :--- | :--- | :--- | :--- |
| `rl:otp:{phone}` | String / Counter | 15m | Rate limiting de pedidos OTP |
| `room:state:{roomId}` | Hash / JSON | 2h | Estado activo da sala de espera |
| `game:state:{gameId}` | JSON | 4h | Snapshot em memória do estado corrente da partida |
| `game:lock:{gameId}` | String (Lock) | 5s | Exclusão mútua para processar jogadas sequencialmente |
| `mm:queue:{mode}` | Sorted Set (score = timestamp) | — | Fila de matchmaking por modalidade (`TWO_PLAYERS` / `FOUR_PLAYERS`) |
| `presence:user:{userId}` | Hash | 5m | Socket actual, sala/partida activa e heartbeat |
| `ws:pubsub:game:{gameId}` | Pub/Sub Channel | — | Difusão entre múltiplas instâncias do backend |

---

## 4. Isolamento Rigoroso — Componente Financeira (Fase 7 — DESACTIVADA)

> [!CAUTION]
> **PROIBIÇÃO NO MVP:** As entidades abaixo servem **apenas como reserva arquitectural de alto nível** conforme PRD Secção 7. **Não deve ser criada nenhuma migração SQL, tabela, endpoint ou simulação** para estas entidades até parecer jurídico formal e licenciamento pelo ISJ.

Entidades reservadas para esquema/serviço separado na Fase 7:
- `wallets`
- `wallet_transactions` (livro razão / ledger de partidas dobradas, **imutável**, append-only, valores armazenados exclusivamente em **inteiros de unidade mínima** — ex.: cêntimos de Kwanza `AOA` — proibindo `FLOAT`/`DOUBLE`)
- `game_entries`
- `escrow_transactions`
- `payouts`
- `payment_providers`
- `reconciliation_records`
