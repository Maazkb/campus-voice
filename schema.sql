-- Campus Voice database. Run this whole file once in the Supabase SQL editor.

create table public.moderators (
  user_id uuid primary key references auth.users (id) on delete cascade
);

create table public.reports (
  id text primary key default substr(replace(gen_random_uuid()::text, '-', ''), 1, 20),
  category text not null,
  location text not null,
  "text" text not null,
  "createdAt" bigint not null,
  anonymous boolean not null default true,
  "authorId" text,
  sample boolean not null default false
);

create table public.updates (
  id text primary key,
  status text not null check (status in ('received', 'forwarded', 'progress', 'resolved')),
  note text not null default '',
  hidden boolean not null default false,
  "ackAt" bigint,
  "fwdAt" bigint,
  "updatedAt" bigint not null,
  sample boolean not null default false
);

create table public.surveys (
  id uuid primary key default gen_random_uuid(),
  phase text not null check (phase in ('baseline', 'followup')),
  q1 int not null check (q1 between 1 and 5),
  q2 int not null check (q2 between 1 and 5),
  q3 text not null check (q3 in ('yes', 'no')),
  q4 text,
  q5 int not null check (q5 between 1 and 5),
  "createdAt" bigint not null
);

create table public.config (
  key text primary key,
  value jsonb not null
);

create or replace function public.is_moderator()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (select 1 from public.moderators where user_id = auth.uid());
$$;

alter table public.moderators enable row level security;
alter table public.reports enable row level security;
alter table public.updates enable row level security;
alter table public.surveys enable row level security;
alter table public.config enable row level security;

-- moderators can see their own row (the site uses this to check sign in)
create policy "moderator reads own row" on public.moderators
  for select to authenticated using (user_id = auth.uid());

-- reports: public can read everything that is not hidden; moderators can read and change all
create policy "public reads visible reports" on public.reports
  for select to anon, authenticated
  using (
    public.is_moderator()
    or not exists (select 1 from public.updates u where u.id = reports.id and u.hidden)
  );

create policy "public files a report" on public.reports
  for insert to anon, authenticated
  with check (
    sample = false
    and "authorId" is null
    and anonymous = true
    and category in ('Facilities and safety', 'Accessibility', 'Academics and exams', 'Hostel and transport', 'Cafeteria and hygiene', 'Digital services (Wi-Fi, portals)', 'Other')
    and char_length(btrim(location)) between 3 and 80
    and char_length(btrim("text")) between 20 and 600
    and "createdAt" between (extract(epoch from now()) * 1000 - 86400000)::bigint
                        and (extract(epoch from now()) * 1000 + 86400000)::bigint
  );

create policy "moderators manage reports" on public.reports
  for all to authenticated
  using (public.is_moderator()) with check (public.is_moderator());

-- updates: public can read; only moderators write
create policy "public reads updates" on public.updates
  for select to anon, authenticated using (true);

create policy "moderators manage updates" on public.updates
  for all to authenticated
  using (public.is_moderator()) with check (public.is_moderator());

-- surveys: anonymous answers; public can add and read (no identity is stored)
create policy "public reads surveys" on public.surveys
  for select to anon, authenticated using (true);

create policy "public answers survey" on public.surveys
  for insert to anon, authenticated
  with check (
    (q3 = 'yes' and q4 in ('I did not know how', 'I did not think anyone would respond', 'I was worried about consequences', 'Other'))
    or (q3 = 'no' and q4 is null)
  );

create policy "moderators manage surveys" on public.surveys
  for all to authenticated
  using (public.is_moderator()) with check (public.is_moderator());

-- config: public reads (survey phase); only moderators write
create policy "public reads config" on public.config
  for select to anon, authenticated using (true);

create policy "moderators manage config" on public.config
  for all to authenticated
  using (public.is_moderator()) with check (public.is_moderator());

-- live updates in the browser
alter publication supabase_realtime add table public.reports, public.updates, public.surveys, public.config;
