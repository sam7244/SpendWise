-- Run once on an existing project that was created from the original schema.sql
-- (new projects get this from schema.sql directly).
ALTER PUBLICATION supabase_realtime ADD TABLE public.budgets;
ALTER PUBLICATION supabase_realtime ADD TABLE public.upi_payments;
