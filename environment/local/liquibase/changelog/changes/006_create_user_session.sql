--liquibase formatted sql

--changeset finzi:006-create-user-session
-- One row per logged-in browser. The session_id is the value of the session cookie.
CREATE TABLE IF NOT EXISTS user_session (
    session_id VARCHAR(64) PRIMARY KEY,
    user_id UUID NOT NULL REFERENCES users (id) ON DELETE CASCADE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    expires_at TIMESTAMPTZ NOT NULL
);

CREATE INDEX IF NOT EXISTS idx_user_session_user_id ON user_session (user_id);
