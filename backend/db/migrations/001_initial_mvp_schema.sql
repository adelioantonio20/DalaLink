-- ============================================================================
-- NÃO TE ERRITES — Migração Inicial do Esquema Relacional MVP (PostgreSQL 16+)
-- Versão: 001 (Fase 2 — Fundação Técnica)
-- Conformidade: ZERO tabelas financeiras (Fase 7 estritamente bloqueada)
-- Cores oficiais do tabuleiro (ADR-006): BLUE, RED, GREEN, PURPLE
-- ============================================================================

CREATE EXTENSION IF NOT EXISTS pgcrypto;

-- Tipos ENUM oficiais do MVP
DO $$ BEGIN
  CREATE TYPE user_status AS ENUM ('ACTIVE', 'SUSPENDED', 'BANNED', 'DELETED');
EXCEPTION WHEN duplicate_object THEN NULL; END $$;

DO $$ BEGIN
  CREATE TYPE otp_purpose AS ENUM ('LOGIN', 'RECOVERY');
EXCEPTION WHEN duplicate_object THEN NULL; END $$;

DO $$ BEGIN
  CREATE TYPE game_mode AS ENUM ('TWO_PLAYERS', 'FOUR_PLAYERS');
EXCEPTION WHEN duplicate_object THEN NULL; END $$;

DO $$ BEGIN
  CREATE TYPE room_visibility AS ENUM ('PRIVATE', 'PUBLIC');
EXCEPTION WHEN duplicate_object THEN NULL; END $$;

DO $$ BEGIN
  CREATE TYPE room_status AS ENUM ('WAITING', 'COUNTDOWN', 'IN_GAME', 'FINISHED', 'CANCELLED');
EXCEPTION WHEN duplicate_object THEN NULL; END $$;

DO $$ BEGIN
  CREATE TYPE game_status AS ENUM ('IN_PROGRESS', 'COMPLETED', 'ABORTED');
EXCEPTION WHEN duplicate_object THEN NULL; END $$;

DO $$ BEGIN
  CREATE TYPE player_color AS ENUM ('BLUE', 'RED', 'GREEN', 'PURPLE');
EXCEPTION WHEN duplicate_object THEN NULL; END $$;

DO $$ BEGIN
  CREATE TYPE connection_status AS ENUM ('CONNECTED', 'DISCONNECTED', 'ABANDONED');
EXCEPTION WHEN duplicate_object THEN NULL; END $$;

DO $$ BEGIN
  CREATE TYPE game_end_reason AS ENUM ('NORMAL_WIN', 'FORFEIT', 'DISCONNECT_TIMEOUT', 'ADMIN_ABORT');
EXCEPTION WHEN duplicate_object THEN NULL; END $$;

DO $$ BEGIN
  CREATE TYPE matchmaking_status AS ENUM ('SEARCHING', 'MATCHED', 'CANCELLED', 'EXPIRED');
EXCEPTION WHEN duplicate_object THEN NULL; END $$;

DO $$ BEGIN
  CREATE TYPE report_category AS ENUM ('CHEATING_SUSPICION', 'ABUSE', 'INTENTIONAL_ABANDON', 'BUG', 'OTHER');
EXCEPTION WHEN duplicate_object THEN NULL; END $$;

DO $$ BEGIN
  CREATE TYPE report_status AS ENUM ('OPEN', 'IN_REVIEW', 'RESOLVED', 'DISMISSED');
EXCEPTION WHEN duplicate_object THEN NULL; END $$;

DO $$ BEGIN
  CREATE TYPE admin_role AS ENUM ('SUPER_ADMIN', 'MODERATOR', 'SUPPORT', 'AUDITOR');
EXCEPTION WHEN duplicate_object THEN NULL; END $$;

DO $$ BEGIN
  CREATE TYPE audit_actor_type AS ENUM ('ADMIN', 'USER', 'SYSTEM');
EXCEPTION WHEN duplicate_object THEN NULL; END $$;

-- 1. Users
CREATE TABLE IF NOT EXISTS users (
  id                UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  phone_e164        VARCHAR(20) NOT NULL UNIQUE,
  phone_verified_at TIMESTAMPTZ,
  status            user_status NOT NULL DEFAULT 'ACTIVE',
  last_login_at     TIMESTAMPTZ,
  created_at        TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at        TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  CONSTRAINT chk_users_angola_e164 CHECK (phone_e164 ~ '^\+2449[0-9]{8}$')
);

-- 2. UserProfiles
CREATE TABLE IF NOT EXISTS user_profiles (
  user_id         UUID PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,
  username        VARCHAR(32) NOT NULL UNIQUE,
  avatar_url      TEXT,
  games_played    INT NOT NULL DEFAULT 0 CHECK (games_played >= 0),
  games_won       INT NOT NULL DEFAULT 0 CHECK (games_won >= 0),
  games_abandoned INT NOT NULL DEFAULT 0 CHECK (games_abandoned >= 0),
  ranking_points  INT NOT NULL DEFAULT 1000,
  updated_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Suporte Auth/Social: otp_verifications, user_sessions, user_blocks
CREATE TABLE IF NOT EXISTS otp_verifications (
  id          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  phone_e164  VARCHAR(20) NOT NULL,
  code_hash   VARCHAR(128) NOT NULL,
  purpose     otp_purpose NOT NULL DEFAULT 'LOGIN',
  attempts    SMALLINT NOT NULL DEFAULT 0 CHECK (attempts >= 0),
  expires_at  TIMESTAMPTZ NOT NULL,
  consumed_at TIMESTAMPTZ,
  created_at  TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS idx_otp_phone_active ON otp_verifications (phone_e164, created_at DESC);

CREATE TABLE IF NOT EXISTS user_sessions (
  id                 UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id            UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  refresh_token_hash VARCHAR(128) NOT NULL UNIQUE,
  device_info        JSONB NOT NULL DEFAULT '{}'::jsonb,
  ip_address         INET,
  revoked_at         TIMESTAMPTZ,
  expires_at         TIMESTAMPTZ NOT NULL,
  created_at         TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS idx_sessions_user ON user_sessions (user_id, revoked_at);

CREATE TABLE IF NOT EXISTS user_blocks (
  blocker_user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  blocked_user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  PRIMARY KEY (blocker_user_id, blocked_user_id),
  CONSTRAINT chk_no_self_block CHECK (blocker_user_id <> blocked_user_id)
);

-- 3. GameRooms
CREATE TABLE IF NOT EXISTS game_rooms (
  id           UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  room_code    VARCHAR(10) NOT NULL UNIQUE,
  host_user_id UUID REFERENCES users(id) ON DELETE SET NULL,
  mode         game_mode NOT NULL,
  visibility   room_visibility NOT NULL,
  status       room_status NOT NULL DEFAULT 'WAITING',
  max_players  SMALLINT NOT NULL CHECK (max_players IN (2, 4)),
  config_json  JSONB NOT NULL DEFAULT '{}'::jsonb,
  created_at   TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  closed_at    TIMESTAMPTZ
);
CREATE INDEX IF NOT EXISTS idx_rooms_status ON game_rooms (status, visibility);

-- 4. Games
CREATE TABLE IF NOT EXISTS games (
  id            UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  room_id       UUID NOT NULL REFERENCES game_rooms(id) ON DELETE RESTRICT,
  mode          game_mode NOT NULL,
  rules_version VARCHAR(32) NOT NULL,
  status        game_status NOT NULL DEFAULT 'IN_PROGRESS',
  current_seq   INT NOT NULL DEFAULT 0 CHECK (current_seq >= 0),
  started_at    TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  finished_at   TIMESTAMPTZ
);
CREATE INDEX IF NOT EXISTS idx_games_room ON games (room_id);
CREATE INDEX IF NOT EXISTS idx_games_status ON games (status);

-- 5. GamePlayers
CREATE TABLE IF NOT EXISTS game_players (
  id                UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  room_id           UUID NOT NULL REFERENCES game_rooms(id) ON DELETE CASCADE,
  game_id           UUID REFERENCES games(id) ON DELETE CASCADE,
  user_id           UUID NOT NULL REFERENCES users(id) ON DELETE RESTRICT,
  seat_index        SMALLINT NOT NULL CHECK (seat_index BETWEEN 0 AND 3),
  color             player_color NOT NULL,
  is_ready          BOOLEAN NOT NULL DEFAULT FALSE,
  connection_status connection_status NOT NULL DEFAULT 'CONNECTED',
  final_rank        SMALLINT CHECK (final_rank BETWEEN 1 AND 4),
  joined_at         TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  left_at           TIMESTAMPTZ,
  CONSTRAINT uq_room_user UNIQUE (room_id, user_id),
  CONSTRAINT uq_room_seat UNIQUE (room_id, seat_index)
);
CREATE INDEX IF NOT EXISTS idx_game_players_game ON game_players (game_id);
CREATE INDEX IF NOT EXISTS idx_game_players_user ON game_players (user_id);

-- 6. GameMoves (Append-only)
CREATE TABLE IF NOT EXISTS game_moves (
  id                   UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  game_id              UUID NOT NULL REFERENCES games(id) ON DELETE RESTRICT,
  seq                  INT NOT NULL CHECK (seq > 0),
  user_id              UUID NOT NULL REFERENCES users(id) ON DELETE RESTRICT,
  dice_value           SMALLINT NOT NULL CHECK (dice_value BETWEEN 1 AND 6),
  piece_index          SMALLINT CHECK (piece_index BETWEEN 0 AND 3),
  from_position        SMALLINT,
  to_position          SMALLINT,
  captured_player_id   UUID REFERENCES users(id) ON DELETE SET NULL,
  captured_piece_index SMALLINT CHECK (captured_piece_index BETWEEN 0 AND 3),
  created_at           TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  CONSTRAINT uq_game_moves_seq UNIQUE (game_id, seq)
);

-- 7. GameEvents (Append-only — Fonte de Auditoria e Replay)
CREATE TABLE IF NOT EXISTS game_events (
  id            UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  game_id       UUID NOT NULL REFERENCES games(id) ON DELETE RESTRICT,
  seq           INT NOT NULL CHECK (seq > 0),
  event_type    VARCHAR(40) NOT NULL,
  actor_user_id UUID REFERENCES users(id) ON DELETE SET NULL,
  payload_json  JSONB NOT NULL DEFAULT '{}'::jsonb,
  created_at    TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  CONSTRAINT uq_game_events_seq UNIQUE (game_id, seq)
);
CREATE INDEX IF NOT EXISTS idx_game_events_game_seq ON game_events (game_id, seq ASC);

-- 8. GameResults
CREATE TABLE IF NOT EXISTS game_results (
  game_id          UUID PRIMARY KEY REFERENCES games(id) ON DELETE RESTRICT,
  winner_user_id   UUID REFERENCES users(id) ON DELETE SET NULL,
  end_reason       game_end_reason NOT NULL,
  placements_json  JSONB NOT NULL,
  duration_seconds INT NOT NULL CHECK (duration_seconds >= 0),
  total_moves      INT NOT NULL CHECK (total_moves >= 0),
  computed_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 9. MatchmakingQueue
CREATE TABLE IF NOT EXISTS matchmaking_queue (
  id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id         UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  mode            game_mode NOT NULL,
  status          matchmaking_status NOT NULL DEFAULT 'SEARCHING',
  matched_room_id UUID REFERENCES game_rooms(id) ON DELETE SET NULL,
  enqueued_at     TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  resolved_at     TIMESTAMPTZ
);
CREATE INDEX IF NOT EXISTS idx_mm_status_mode ON matchmaking_queue (status, mode, enqueued_at ASC);

-- 10. Notifications
CREATE TABLE IF NOT EXISTS notifications (
  id         UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id    UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  type       VARCHAR(40) NOT NULL,
  title      VARCHAR(120) NOT NULL,
  body       TEXT NOT NULL,
  data_json  JSONB,
  read_at    TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS idx_notifications_user ON notifications (user_id, created_at DESC);

-- 11. AdminUsers
CREATE TABLE IF NOT EXISTS admin_users (
  id            UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  email         VARCHAR(160) NOT NULL UNIQUE,
  password_hash TEXT NOT NULL,
  full_name     VARCHAR(120) NOT NULL,
  role          admin_role NOT NULL,
  is_active     BOOLEAN NOT NULL DEFAULT TRUE,
  mfa_enabled   BOOLEAN NOT NULL DEFAULT FALSE,
  created_at    TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 12. Reports
CREATE TABLE IF NOT EXISTS reports (
  id                UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  reporter_user_id  UUID NOT NULL REFERENCES users(id) ON DELETE RESTRICT,
  reported_user_id  UUID REFERENCES users(id) ON DELETE SET NULL,
  game_id           UUID REFERENCES games(id) ON DELETE SET NULL,
  category          report_category NOT NULL,
  description       TEXT NOT NULL,
  status            report_status NOT NULL DEFAULT 'OPEN',
  assigned_admin_id UUID REFERENCES admin_users(id) ON DELETE SET NULL,
  resolution_notes  TEXT,
  created_at        TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at        TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS idx_reports_status ON reports (status, created_at DESC);

-- 13. AuditLogs (Append-only)
CREATE TABLE IF NOT EXISTS audit_logs (
  id            UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  actor_type    audit_actor_type NOT NULL,
  actor_id      UUID,
  action        VARCHAR(80) NOT NULL,
  target_type   VARCHAR(40) NOT NULL,
  target_id     UUID,
  metadata_json JSONB NOT NULL DEFAULT '{}'::jsonb,
  ip_address    INET,
  created_at    TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS idx_audit_logs_created ON audit_logs (created_at DESC);
CREATE INDEX IF NOT EXISTS idx_audit_logs_target ON audit_logs (target_type, target_id);
