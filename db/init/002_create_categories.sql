CREATE TABLE IF NOT EXISTS categories (
    id UUID PRIMARY KEY,
    -- TODO: make NOT NULL once users and authentication exist
    user_id UUID,
    name VARCHAR(100) NOT NULL,
    type VARCHAR(20) NOT NULL
);

-- Default categories, shared by all users (user_id is NULL).
-- Only Groceries is supported for now. The API lets the LLM choose from this
-- table when a transaction is saved, so add a row here to add a category.
INSERT INTO categories (id, user_id, name, type)
VALUES ('3f6c1c52-8b0e-4d58-9a43-6d2f5a1e7b01', NULL, 'Groceries', 'expense')
ON CONFLICT (id) DO NOTHING;
