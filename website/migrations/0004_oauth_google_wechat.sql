-- 0004: Google OAuth & WeChat Open Platform QR Login identity fields

ALTER TABLE users ADD COLUMN google_sub TEXT;
ALTER TABLE users ADD COLUMN wechat_openid TEXT;
ALTER TABLE users ADD COLUMN wechat_unionid TEXT;
ALTER TABLE users ADD COLUMN display_name TEXT;
ALTER TABLE users ADD COLUMN avatar_url TEXT;

CREATE UNIQUE INDEX IF NOT EXISTS idx_users_google_sub
  ON users(google_sub) WHERE google_sub IS NOT NULL;

CREATE UNIQUE INDEX IF NOT EXISTS idx_users_wechat_openid
  ON users(wechat_openid) WHERE wechat_openid IS NOT NULL;

CREATE UNIQUE INDEX IF NOT EXISTS idx_users_wechat_unionid
  ON users(wechat_unionid) WHERE wechat_unionid IS NOT NULL;
