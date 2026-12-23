-- Clear Skies, update 4: ten sky conditions, longer letters, and a few extra facts per post.
-- Run this ONCE, after migration.sql and migration_003: SQL Editor > New query > paste all > Run.
-- It runs as one transaction: if any line fails, nothing is changed.
--
-- How old skies are converted:
--   clear  -> clear        cloudy -> cloudy       rainy -> rain
--   hazy   -> haze         heavy  -> haze         red   -> haze
-- Heavy haze and Red sky both become Haze, because an old post can't tell us whether there was
-- really smoke or a fire. This can't be undone later (we no longer know which of the three it was).

begin;

-- 1. The ten choices. These words must match SkyCondition.swift exactly.
create type public.sky_condition as enum (
  'clear', 'cloudy', 'rain', 'heavy_rain', 'wind',
  'flood', 'haze', 'smoke_or_ash', 'fire', 'dry_spell'
);

alter table public.skies rename column haze_level to condition;

alter table public.skies
  alter column condition type public.sky_condition
  using (case condition::text
           when 'rainy' then 'rain'
           when 'hazy'  then 'haze'
           when 'heavy' then 'haze'
           when 'red'   then 'haze'
           else condition::text            -- clear and cloudy keep their name
         end)::public.sky_condition;

drop type public.haze_level;               -- nothing uses the old list any more

-- 2. Letters can be 400 characters (they were 200).
alter table public.skies drop constraint skies_note_check;
alter table public.skies add constraint skies_note_check check (char_length(note) <= 400);

-- 3. The city's temperature when the sky was posted, in Celsius. Air quality uses the existing "aqi"
--    column. The app fills both from the weather service. Empty means "we don't know".
alter table public.skies
  add column temperature_c real check (temperature_c between -100 and 70);

-- 4. A small copy of the photo, so the globe can show many photos and stay smooth.
alter table public.skies
  add column thumb_path text check (char_length(thumb_path) <= 200);

commit;
