--liquibase formatted sql

--changeset finzi:002-create-categories
-- The starting set of categories. Every new user gets their own copy of these rows in
-- the categories table (see the users repository in the API), and can then add, edit
-- or delete their copies. Editing this table only affects users created afterwards.
CREATE TABLE IF NOT EXISTS default_categories (
    name VARCHAR(100) PRIMARY KEY,
    -- income, expense or savings; the dashboard totals each type separately
    type VARCHAR(20) NOT NULL CHECK (type IN ('income', 'expense', 'savings')),
    -- Tells the LLM when to use the category
    description TEXT NOT NULL
);

-- Each user's own categories. The LLM chooses one of the user's expense categories when
-- a receipt is saved, guided by the description.
CREATE TABLE IF NOT EXISTS categories (
    id UUID PRIMARY KEY,
    -- The foreign key to users is added in 007, after the users table exists
    user_id UUID NOT NULL,
    name VARCHAR(100) NOT NULL,
    type VARCHAR(20) NOT NULL CHECK (type IN ('income', 'expense', 'savings')),
    description TEXT NOT NULL,
    CONSTRAINT uq_categories_user_id_name UNIQUE (user_id, name)
);

INSERT INTO default_categories (name, type, description) VALUES
    ('Groceries', 'expense',
     'Food and drink bought at a store to cook and eat at home, such as vegetables, meat, milk, bread and pantry staples. Not for restaurant meals, takeout or delivery, which belong in Food.'),
    ('Utilities', 'expense',
     'Recurring bills for home services, such as electricity, water, gas, internet, phone and trash collection.'),
    ('Food', 'expense',
     'Prepared meals and drinks bought ready to eat, such as restaurants, cafes, takeout, food delivery and snacks on the go. Not for ingredients bought to cook at home, which belong in Groceries.'),
    ('Housing', 'expense',
     'The cost of the home itself, such as rent, mortgage payments, property tax, home insurance and major repairs or renovation. Not for everyday supplies used in the home, which belong in Household.'),
    ('Transportation', 'expense',
     'Getting around, such as fuel, public transit fares, taxis and ride-hailing, parking, tolls, and car maintenance.'),
    ('Health', 'expense',
     'Medical and wellbeing costs, such as doctor and dental visits, medicine, pharmacy items, health insurance and gym memberships.'),
    ('Household', 'expense',
     'Everyday supplies and items for running the home, such as cleaning products, toiletries, paper goods, light bulbs, kitchenware and small furnishings. Not for rent, mortgage or major repairs, which belong in Housing.'),
    ('Entertainment', 'expense',
     'Leisure and fun, such as movies, concerts, games, streaming subscriptions, books, hobbies and events.'),
    ('Debts', 'expense',
     'Payments toward money owed, such as credit card payments, loan repayments, student loans and interest or late fees.'),
    ('Salary', 'income',
     'Money earned from work, such as a monthly salary, wages, overtime pay, bonuses and freelance or side-job payments.'),
    ('Emergency Fund', 'savings',
     'Money set aside for unexpected costs, such as transfers into an emergency or rainy-day savings account.')
ON CONFLICT (name) DO NOTHING;
