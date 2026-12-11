CREATE TABLE IF NOT EXISTS categories (
    id UUID PRIMARY KEY,
    -- TODO: make NOT NULL once users and authentication exist
    user_id UUID,
    name VARCHAR(100) NOT NULL,
    type VARCHAR(20) NOT NULL
);

CREATE TABLE IF NOT EXISTS transactions (
    id UUID PRIMARY KEY,
    -- TODO: make NOT NULL once users and authentication exist
    user_id UUID,
    receipt_id UUID NOT NULL REFERENCES receipts (id),
    category_id UUID REFERENCES categories (id),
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
    unit_price NUMERIC(12, 2) NOT NULL,
    -- Derived: quantity * unit_price, calculated by the API
    amount NUMERIC(12, 2) NOT NULL,
    category_id UUID REFERENCES categories (id)
);

CREATE INDEX IF NOT EXISTS idx_transactions_receipt_id ON transactions (receipt_id);
CREATE INDEX IF NOT EXISTS idx_transaction_items_transaction_id ON transaction_items (transaction_id);
