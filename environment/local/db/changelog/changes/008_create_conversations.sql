--liquibase formatted sql

--changeset finzi:008-create-conversations
-- One chat thread between a user and the Ask Finzi agent.
CREATE TABLE IF NOT EXISTS conversations (
    id UUID PRIMARY KEY,
    user_id UUID NOT NULL REFERENCES users (id) ON DELETE CASCADE,
    title VARCHAR(255)
);
CREATE INDEX IF NOT EXISTS idx_conversations_user_id ON conversations (user_id);

-- One message in a conversation. sequence orders the messages within the conversation.
CREATE TABLE IF NOT EXISTS messages (
    id UUID PRIMARY KEY,
    conversation_id UUID NOT NULL REFERENCES conversations (id) ON DELETE CASCADE,
    sequence INTEGER NOT NULL,
    role VARCHAR(10) NOT NULL CHECK (role IN ('human', 'ai', 'tool')),
    content TEXT NOT NULL DEFAULT '',
    -- Set on a tool message: the id of the tool call it answers
    tool_call_id VARCHAR(255),
    -- Set on a tool message: the name of the tool that ran
    tool_name VARCHAR(255),
    -- Set on an ai message: the tool calls it requested, as a JSON array
    tool_calls JSONB,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT uq_messages_conversation_id_sequence UNIQUE (conversation_id, sequence)
);
