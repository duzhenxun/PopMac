-- 0003: Desktop App Browser Authorization Sessions (popmac:// deep link + poll fallback)

CREATE TABLE IF NOT EXISTS desktop_auth_sessions (
  state         TEXT PRIMARY KEY,
  status        TEXT NOT NULL DEFAULT 'pending', -- 'pending' | 'approved' | 'consumed'
  user_id       TEXT,
  email         TEXT,
  session_token TEXT,
  expires_at    INTEGER NOT NULL,
  created_at    INTEGER NOT NULL,
  approved_at   INTEGER,
  consumed_at   INTEGER
);

CREATE INDEX IF NOT EXISTS idx_desktop_auth_expires ON desktop_auth_sessions(expires_at);
