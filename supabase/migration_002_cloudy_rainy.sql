-- Run this ONCE in the Supabase SQL editor if you already ran migration.sql before
-- "Cloudy" and "Rainy" were added to the app. (A fresh database already has them.)
-- Safe to run twice: IF NOT EXISTS skips values that are already there.

alter type public.haze_level add value if not exists 'cloudy' before 'hazy';
alter type public.haze_level add value if not exists 'rainy' before 'hazy';
