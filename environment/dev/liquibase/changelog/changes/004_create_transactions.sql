--liquibase formatted sql

--changeset finzi:004-create-transactions
CREATE TABLE IF NOT EXISTS transactions (
    id UUID PRIMARY KEY,
    -- TODO: make NOT NULL once users and authentication exist
    user_id UUID,
    -- NULL for a transaction the user entered by hand, without a receipt
    receipt_id UUID REFERENCES receipts (id),
    -- One of the user's categories: chosen by the user for a manual transaction, or by
    -- the LLM from the user's expense categories when a receipt is saved
    category_id UUID NOT NULL REFERENCES categories (id),
    -- The currency of every amount in the transaction, from the currencies table
    currency_id UUID NOT NULL REFERENCES currencies (id),
    -- How the currency was detected: a symbol on the items, the merchant's location or the
    -- default currency, or that the user chose it
    currency_inference_reason TEXT NOT NULL,
    merchant VARCHAR(255) NOT NULL,
    transaction_date DATE NOT NULL,
    -- Derived: the sum of transaction_items.amount, calculated by the API
    total_amount NUMERIC(12, 2) NOT NULL
);

CREATE TABLE IF NOT EXISTS transaction_items (
    id UUID PRIMARY KEY,
    transaction_id UUID NOT NULL REFERENCES transactions (id) ON DELETE CASCADE,
    item_name VARCHAR(255) NOT NULL,
    quantity NUMERIC(10, 3) NOT NULL,
    -- Informational: amount / quantity, derived by the API when the transaction is created
    unit_price NUMERIC(12, 2) NOT NULL,
    -- Source of truth: the reviewed line total, stored as sent
    amount NUMERIC(12, 2) NOT NULL,
    category_id UUID REFERENCES categories (id)
);

CREATE INDEX IF NOT EXISTS idx_transactions_receipt_id ON transactions (receipt_id);
CREATE INDEX IF NOT EXISTS idx_transaction_items_transaction_id ON transaction_items (transaction_id);
