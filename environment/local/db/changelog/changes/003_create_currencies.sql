--liquibase formatted sql

--changeset finzi:003-create-currencies
CREATE TABLE IF NOT EXISTS currencies (
    id UUID PRIMARY KEY,
    -- ISO 4217 code, for example PHP
    currency_code VARCHAR(3) NOT NULL UNIQUE,
    -- The English name, for example Philippine Peso
    currency_name VARCHAR(100) NOT NULL,
    -- The symbol shown next to amounts, for example ₱
    currency_symbol VARCHAR(8) NOT NULL
);

-- The supported currencies. The API lets the LLM choose from this table when a receipt is
-- structured, and shows the symbol beside amounts, so every symbol is different from the
-- others: "$" is only USD, and the other dollars and the yuan use a prefix (A$, CN¥).
-- Receipts are in English, so a symbol is Latin-alphabet text or a currency sign; AED has no
-- symbol of its own in Latin letters, so its code is used.
-- PHP stays in the list because it is the default_currency of every new user (see 005);
-- users.default_currency refers to this table, so PHP can't be removed while it is used.
-- Add, change or remove rows with the /currencies endpoints.
INSERT INTO currencies (id, currency_code, currency_name, currency_symbol)
SELECT gen_random_uuid(), v.currency_code, v.currency_name, v.currency_symbol
FROM (VALUES
    ('AED', 'United Arab Emirates Dirham', 'AED'),
    ('AUD', 'Australian Dollar', 'A$'),
    ('CNY', 'Chinese Yuan', 'CN¥'),
    ('EUR', 'Euro', '€'),
    ('GBP', 'British Pound', '£'),
    ('JPY', 'Japanese Yen', '¥'),
    ('KRW', 'South Korean Won', '₩'),
    ('PHP', 'Philippine Peso', '₱'),
    ('USD', 'US Dollar', '$')
) AS v (currency_code, currency_name, currency_symbol)
ON CONFLICT (currency_code) DO NOTHING;
