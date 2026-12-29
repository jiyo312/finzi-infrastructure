--liquibase formatted sql

--changeset finzi:007-link-categories-to-users splitStatements:false
-- categories is created in 002, before the users table (005), so its foreign key to
-- users is added here. Deleting a user deletes their categories.
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM pg_constraint WHERE conname = 'fk_categories_user_id'
    ) THEN
        ALTER TABLE categories
            ADD CONSTRAINT fk_categories_user_id
            FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE;
    END IF;
END $$;
