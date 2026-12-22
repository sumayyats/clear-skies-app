-- Clear Skies, update 3: nobody can call the two posting-limit functions directly.
-- Run this ONCE, after migration.sql: SQL Editor > New query > paste all > Run.
-- The limits keep working, because the database's own triggers still run these functions.
-- This clears a warning in Supabase's Security Advisor.

revoke execute on function public.enforce_sky_rate_limit() from public, anon, authenticated;
revoke execute on function public.enforce_report_rate_limit() from public, anon, authenticated;
