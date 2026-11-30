-- Clear Skies: database setup for Supabase.
-- Run this ONCE in the Supabase dashboard: SQL Editor > New query > paste > Run.
-- Safe to read first: it only creates the two tables, their security rules, a posting
-- limit and one photo bucket. See supabase/README.md for the steps and what each part does.

-- ---------------------------------------------------------------------------
-- 1. Types
-- ---------------------------------------------------------------------------
create type public.haze_level as enum ('clear', 'cloudy', 'rainy', 'hazy', 'heavy', 'red');
create type public.sky_status as enum ('pending', 'approved', 'rejected', 'archived');

-- ---------------------------------------------------------------------------
-- 2. Tables
-- ---------------------------------------------------------------------------
create table public.skies (
  id           uuid primary key default gen_random_uuid(),
  created_at   timestamptz not null default now(),
  -- The anonymous user id the app signs in with behind the scenes. Filled in by the server.
  author_id    uuid not null default auth.uid() references auth.users (id) on delete cascade,
  city         text not null check (char_length(city) between 1 and 120),
  region       text check (char_length(region) <= 120),
  country_code text not null check (country_code ~ '^[A-Z]{2}$'),
  -- CITY CENTRE only. Never an exact location or address.
  lat          double precision not null check (lat between -90 and 90),
  lng          double precision not null check (lng between -180 and 180),
  photo_path   text not null check (char_length(photo_path) <= 200),
  haze_level   public.haze_level not null,
  note         text check (char_length(note) <= 200),
  aqi          integer check (aqi between 0 and 1000),
  tags         text[] not null default '{}' check (cardinality(tags) <= 5),
  status       public.sky_status not null default 'pending'
);

create index skies_status_created_idx on public.skies (status, created_at desc);
create index skies_author_created_idx on public.skies (author_id, created_at desc);

create table public.reports (
  id          uuid primary key default gen_random_uuid(),
  sky_id      uuid not null references public.skies (id) on delete cascade,
  reporter_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  created_at  timestamptz not null default now(),
  reason      text not null check (char_length(reason) between 1 and 300),
  -- One report per person per post, so nobody can flood you.
  unique (sky_id, reporter_id)
);

-- ---------------------------------------------------------------------------
-- 3. Row Level Security: who can do what
--    RLS is ON for both tables. With no policy, the answer is "nobody".
--    There are NO update or delete policies, so the app can never change or remove rows.
--    You moderate from the dashboard, which uses a different, powerful role.
-- ---------------------------------------------------------------------------
alter table public.skies   enable row level security;
alter table public.reports enable row level security;

-- Everyone (even before signing in) can read APPROVED skies only.
create policy "read approved skies"
  on public.skies for select
  to anon, authenticated
  using (status = 'approved');

-- People can also see their OWN posts, so the app can say "waiting for review".
create policy "read own skies"
  on public.skies for select
  to authenticated
  using (author_id = auth.uid());

-- A signed-in (anonymous) user can add a sky only as themselves and only as "pending".
create policy "post pending skies as yourself"
  on public.skies for insert
  to authenticated
  with check (author_id = auth.uid() and status = 'pending');

-- A signed-in user can report a post as themselves. Nobody can read reports from the app.
create policy "report as yourself"
  on public.reports for insert
  to authenticated
  with check (reporter_id = auth.uid());

-- ---------------------------------------------------------------------------
-- 4. Posting limits (so one person cannot flood the globe or your inbox)
--    3 skies per user per 24 hours, 20 reports per user per 24 hours. Change the numbers if you like.
-- ---------------------------------------------------------------------------
create or replace function public.enforce_sky_rate_limit()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if (select count(*) from public.skies
        where author_id = new.author_id
          and created_at > now() - interval '24 hours') >= 3 then
    raise exception 'Daily posting limit reached. Please try again tomorrow.'
      using errcode = 'P0001';
  end if;
  return new;
end;
$$;

create trigger skies_rate_limit
  before insert on public.skies
  for each row execute function public.enforce_sky_rate_limit();

create or replace function public.enforce_report_rate_limit()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if (select count(*) from public.reports
        where reporter_id = new.reporter_id
          and created_at > now() - interval '24 hours') >= 20 then
    raise exception 'Daily report limit reached.' using errcode = 'P0001';
  end if;
  return new;
end;
$$;

create trigger reports_rate_limit
  before insert on public.reports
  for each row execute function public.enforce_report_rate_limit();

-- ---------------------------------------------------------------------------
-- 5. Photo storage: one bucket, small files, images only
--    Public bucket: anyone with the (unguessable) file path can see the file, and paths are
--    only ever revealed by approved posts. Each user may only upload into their own folder
--    ("<their user id>/<file>"). There is no update or delete policy.
-- ---------------------------------------------------------------------------
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('sky-photos', 'sky-photos', true, 1572864, array['image/jpeg', 'image/heic'])
on conflict (id) do update
  set public = excluded.public,
      file_size_limit = excluded.file_size_limit,
      allowed_mime_types = excluded.allowed_mime_types;

create policy "upload photos into your own folder"
  on storage.objects for insert
  to authenticated
  with check (
    bucket_id = 'sky-photos'
    and (storage.foldername(name))[1] = auth.uid()::text
  );
