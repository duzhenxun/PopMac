-- PopMac Cloud AI & Membership D1 Schema (modeled after tryrealshot.com)

CREATE TABLE IF NOT EXISTS users (
  id                   TEXT PRIMARY KEY,
  email                TEXT UNIQUE NOT NULL,
  credit_balance       INTEGER NOT NULL DEFAULT 0,
  free_credits_granted INTEGER NOT NULL DEFAULT 0,
  creem_customer_id    TEXT,
  created_at           INTEGER NOT NULL,
  updated_at           INTEGER NOT NULL,
  last_login_at        INTEGER NOT NULL
);

CREATE INDEX IF NOT EXISTS idx_users_updated ON users(updated_at);
CREATE INDEX IF NOT EXISTS idx_users_creem_customer ON users(creem_customer_id);

CREATE TABLE IF NOT EXISTS app_settings (
  key        TEXT PRIMARY KEY,
  value      TEXT NOT NULL,
  updated_at INTEGER NOT NULL
);

CREATE TABLE IF NOT EXISTS email_otp_codes (
  id         TEXT PRIMARY KEY,
  email      TEXT NOT NULL,
  code_hash  TEXT NOT NULL,
  expires_at INTEGER NOT NULL,
  attempts   INTEGER NOT NULL DEFAULT 0,
  used_at    INTEGER,
  created_at INTEGER NOT NULL
);

CREATE INDEX IF NOT EXISTS idx_otp_email_created ON email_otp_codes(email, created_at);

CREATE TABLE IF NOT EXISTS orders (
  id                TEXT PRIMARY KEY,
  user_id           TEXT NOT NULL REFERENCES users(id),
  provider          TEXT NOT NULL,          -- 'mock' | 'creem' | 'lemonsqueezy'
  provider_order_id TEXT UNIQUE NOT NULL,
  plan              TEXT NOT NULL,          -- 'lite' | 'starter' | 'pro'
  product_type      TEXT NOT NULL,
  amount_cents      INTEGER NOT NULL,
  currency          TEXT NOT NULL DEFAULT 'USD',
  status            TEXT NOT NULL,          -- 'pending' | 'paid' | 'refunded'
  credits_granted   INTEGER NOT NULL DEFAULT 0,
  paid_at           INTEGER,
  created_at        INTEGER NOT NULL
);

CREATE INDEX IF NOT EXISTS idx_orders_user ON orders(user_id, created_at);
CREATE INDEX IF NOT EXISTS idx_orders_created ON orders(created_at);

CREATE TABLE IF NOT EXISTS credit_ledger (
  id            TEXT PRIMARY KEY,
  user_id       TEXT NOT NULL REFERENCES users(id),
  delta         INTEGER NOT NULL,
  balance_after INTEGER NOT NULL,
  kind          TEXT NOT NULL,              -- 'signup_bonus' | 'purchase' | 'ai_deduct' | 'ai_refund' | 'refund_revoke' | 'admin_grant' | 'admin_deduct'
  ref_id        TEXT,
  note          TEXT,
  created_at    INTEGER NOT NULL
);

CREATE INDEX IF NOT EXISTS idx_ledger_user ON credit_ledger(user_id, created_at);
CREATE UNIQUE INDEX IF NOT EXISTS idx_ledger_purchase_ref
  ON credit_ledger(kind, ref_id)
  WHERE kind = 'purchase' AND ref_id IS NOT NULL;

CREATE TABLE IF NOT EXISTS ai_usage_logs (
  id                TEXT PRIMARY KEY,
  user_id           TEXT NOT NULL REFERENCES users(id),
  action            TEXT NOT NULL,          -- 'chat' | 'batch' | 'quick_ask'
  model             TEXT NOT NULL,
  prompt_tokens     INTEGER NOT NULL DEFAULT 0,
  completion_tokens INTEGER NOT NULL DEFAULT 0,
  credits_charged   INTEGER NOT NULL DEFAULT 0,
  status            TEXT NOT NULL,          -- 'ok' | 'error'
  error_message     TEXT,
  latency_ms        INTEGER NOT NULL DEFAULT 0,
  created_at        INTEGER NOT NULL
);

CREATE INDEX IF NOT EXISTS idx_ai_logs_user ON ai_usage_logs(user_id, created_at);
CREATE INDEX IF NOT EXISTS idx_ai_logs_created ON ai_usage_logs(created_at);

CREATE TABLE IF NOT EXISTS webhook_events (
  event_id     TEXT PRIMARY KEY,
  source       TEXT NOT NULL,
  processed_at INTEGER NOT NULL
);

CREATE TABLE IF NOT EXISTS rate_limits (
  bucket_key   TEXT PRIMARY KEY,
  count        INTEGER NOT NULL DEFAULT 0,
  window_start INTEGER NOT NULL,
  updated_at   INTEGER NOT NULL
);
