-- SpendWise Supabase Schema
-- Run this in Supabase SQL Editor to set up the database

-- Enable UUID extension
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- transactions
CREATE TABLE IF NOT EXISTS public.transactions (
    id                TEXT PRIMARY KEY DEFAULT uuid_generate_v4()::TEXT,
    user_id           UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    category_id       TEXT,
    title             TEXT NOT NULL,
    amount            NUMERIC NOT NULL,
    type              TEXT NOT NULL CHECK (type IN ('debit', 'credit')),
    payment_method    TEXT CHECK (payment_method IN ('upi', 'cash', 'card', 'netbanking', 'manual')),
    upi_transaction_id TEXT,
    upi_ref_id        TEXT,
    status            TEXT NOT NULL DEFAULT 'completed' CHECK (status IN ('pending', 'completed', 'failed')),
    note              TEXT,
    transaction_date  TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    created_at        TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at        TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    client_id         TEXT UNIQUE
);

-- budgets
CREATE TABLE IF NOT EXISTS public.budgets (
    id          TEXT PRIMARY KEY DEFAULT uuid_generate_v4()::TEXT,
    user_id     UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    category_id TEXT,
    amount      NUMERIC NOT NULL,
    period      TEXT NOT NULL CHECK (period IN ('monthly', 'weekly')),
    month       INTEGER,
    year        INTEGER,
    created_at  TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- upi_payments
CREATE TABLE IF NOT EXISTS public.upi_payments (
    id                  TEXT PRIMARY KEY DEFAULT uuid_generate_v4()::TEXT,
    user_id             UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    transaction_id      TEXT REFERENCES public.transactions(id),
    amount              NUMERIC NOT NULL,
    payee_upi           TEXT NOT NULL,
    upi_transaction_id  TEXT,
    upi_ref_id          TEXT,
    callback_status     TEXT,
    verified_status     TEXT NOT NULL DEFAULT 'pending' CHECK (verified_status IN ('pending', 'success', 'failed')),
    initiated_at        TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    verified_at         TIMESTAMPTZ,
    raw_callback_params JSONB
);

-- categories
CREATE TABLE IF NOT EXISTS public.categories (
    id          TEXT PRIMARY KEY DEFAULT uuid_generate_v4()::TEXT,
    user_id     UUID REFERENCES auth.users(id) ON DELETE CASCADE,
    name        TEXT NOT NULL,
    icon        TEXT NOT NULL,
    color       TEXT NOT NULL,
    is_default  BOOLEAN NOT NULL DEFAULT FALSE
);

-- Row Level Security
ALTER TABLE public.transactions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.budgets ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.upi_payments ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.categories ENABLE ROW LEVEL SECURITY;

-- Policies — users can only access their own data
CREATE POLICY "Users can manage their own transactions"
    ON public.transactions FOR ALL
    USING (auth.uid() = user_id);

CREATE POLICY "Users can manage their own budgets"
    ON public.budgets FOR ALL
    USING (auth.uid() = user_id);

CREATE POLICY "Users can manage their own UPI payments"
    ON public.upi_payments FOR ALL
    USING (auth.uid() = user_id);

CREATE POLICY "Users can read their own and default categories"
    ON public.categories FOR SELECT
    USING (auth.uid() = user_id OR is_default = TRUE);

-- Enable Realtime on every synced table (device pulls live changes through RealtimeManager)
ALTER PUBLICATION supabase_realtime ADD TABLE public.transactions;
ALTER PUBLICATION supabase_realtime ADD TABLE public.budgets;
ALTER PUBLICATION supabase_realtime ADD TABLE public.upi_payments;
-- DELETE events carry only the primary key (RLS) and cannot be filtered by user_id;
-- the device only needs the id to remove its local copy

-- Default categories seed
INSERT INTO public.categories (id, user_id, name, icon, color, is_default) VALUES
    ('cat-food',        NULL, 'Food & Dining',    'fork.knife',                     '#FF6B6B', TRUE),
    ('cat-transport',   NULL, 'Transport',         'car.fill',                       '#4ECDC4', TRUE),
    ('cat-shopping',    NULL, 'Shopping',          'bag.fill',                       '#45B7D1', TRUE),
    ('cat-entertain',   NULL, 'Entertainment',     'tv.fill',                        '#96CEB4', TRUE),
    ('cat-bills',       NULL, 'Bills & Utilities', 'bolt.fill',                      '#FFEAA7', TRUE),
    ('cat-health',      NULL, 'Healthcare',        'heart.fill',                     '#DDA0DD', TRUE),
    ('cat-education',   NULL, 'Education',         'book.fill',                      '#98D8C8', TRUE),
    ('cat-investment',  NULL, 'Investment',        'chart.line.uptrend.xyaxis',      '#F7DC6F', TRUE),
    ('cat-income',      NULL, 'Income',            'indianrupeesign.circle.fill',    '#82E0AA', TRUE),
    ('cat-other',       NULL, 'Other',             'ellipsis.circle.fill',           '#AEB6BF', TRUE)
ON CONFLICT (id) DO NOTHING;
