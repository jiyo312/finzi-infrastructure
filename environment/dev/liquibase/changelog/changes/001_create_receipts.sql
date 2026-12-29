--liquibase formatted sql

--changeset finzi:001-create-receipts
CREATE TABLE IF NOT EXISTS receipts (
    id UUID PRIMARY KEY,
    -- TODO: make NOT NULL once users and authentication exist
    user_id UUID,
    file_url TEXT NOT NULL,
    extracted_data JSONB,
    status VARCHAR(30) NOT NULL,
    created_at TIMESTAMP DEFAULT NOW()
);
