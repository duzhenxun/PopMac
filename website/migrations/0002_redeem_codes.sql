-- 0002: Activation / Redemption Codes MVP for PopMac Cloud AI Credits

CREATE TABLE IF NOT EXISTS redeem_codes (
  code            TEXT PRIMARY KEY,          -- e.g. POPMAC-ABCD-EFGH-JKLM
  credits         INTEGER NOT NULL,
  plan_label      TEXT NOT NULL DEFAULT 'starter',
  max_uses        INTEGER NOT NULL DEFAULT 1,
  used_count      INTEGER NOT NULL DEFAULT 0,
  note            TEXT NOT NULL DEFAULT '',
  expires_at      INTEGER,
  disabled        INTEGER NOT NULL DEFAULT 0,
  created_at      INTEGER NOT NULL
);

CREATE INDEX IF NOT EXISTS idx_redeem_codes_created ON redeem_codes(created_at);

CREATE TABLE IF NOT EXISTS code_redemptions (
  id              TEXT PRIMARY KEY,
  code            TEXT NOT NULL REFERENCES redeem_codes(code),
  user_id         TEXT NOT NULL REFERENCES users(id),
  credits_granted INTEGER NOT NULL,
  redeemed_at     INTEGER NOT NULL,
  UNIQUE(code, user_id)
);

CREATE INDEX IF NOT EXISTS idx_redemptions_user ON code_redemptions(user_id, redeemed_at);
