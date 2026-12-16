CREATE TABLE IF NOT EXISTS users (
    id UUID PRIMARY KEY,
    -- Not unique: two identity providers may report the same email for different accounts
    email VARCHAR(320),
    name VARCHAR(255),
    -- Used when a receipt shows no currency clue, and preselected for a manual transaction.
    -- Every new user starts with PHP and can change it.
    default_currency VARCHAR(3) NOT NULL DEFAULT 'PHP'
        REFERENCES currencies (currency_code) ON UPDATE CASCADE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
-- For a database created before default_currency existed; does nothing on a new one
ALTER TABLE users
    ADD COLUMN IF NOT EXISTS default_currency VARCHAR(3) NOT NULL DEFAULT 'PHP'
        REFERENCES currencies (currency_code) ON UPDATE CASCADE;

-- Links an external login (for example a Google account) to an internal user.
-- A user is found by (issuer, provider_user_id), never by email.
CREATE TABLE IF NOT EXISTS user_identities (
    id UUID PRIMARY KEY,
    user_id UUID NOT NULL REFERENCES users (id) ON DELETE CASCADE,
    -- The token's iss claim, for example https://accounts.google.com
    issuer VARCHAR(255) NOT NULL,
    -- Short label for the provider, for example google
    provider VARCHAR(50) NOT NULL,
    -- The token's sub claim: the provider's permanent id for the account
    provider_user_id VARCHAR(255) NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT uq_user_identities_issuer_provider_user_id UNIQUE (issuer, provider_user_id)
);

CREATE INDEX IF NOT EXISTS idx_user_identities_user_id ON user_identities (user_id);
