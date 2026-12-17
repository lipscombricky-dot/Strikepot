-- StrikePot initial Supabase schema
create extension if not exists pgcrypto;

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  display_name text not null default '',
  created_at timestamptz not null default now()
);

create table if not exists public.organizations (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  owner_id uuid not null references auth.users(id),
  created_at timestamptz not null default now()
);

create table if not exists public.organization_members (
  organization_id uuid not null references public.organizations(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  role text not null check (role in ('owner','admin','organizer','scorer','bowler')),
  created_at timestamptz not null default now(),
  primary key (organization_id, user_id)
);

create table if not exists public.events (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations(id) on delete cascade,
  name text not null,
  event_date date,
  status text not null default 'draft' check (status in ('draft','open','active','completed','cancelled')),
  created_by uuid not null references auth.users(id),
  created_at timestamptz not null default now()
);

create table if not exists public.event_participants (
  id uuid primary key default gen_random_uuid(),
  event_id uuid not null references public.events(id) on delete cascade,
  user_id uuid references auth.users(id),
  display_name text not null,
  status text not null default 'registered' check (status in ('registered','withdrawn')),
  created_at timestamptz not null default now()
);

create table if not exists public.pots (
  id uuid primary key default gen_random_uuid(),
  event_id uuid not null references public.events(id) on delete cascade,
  name text not null,
  entry_fee_cents integer not null check (entry_fee_cents >= 0),
  games_per_entry integer not null default 3 check (games_per_entry between 1 and 12),
  scoring_type text not null default 'scratch' check (scoring_type in ('scratch')),
  payout_percentages integer[] not null default array[60,30,10],
  status text not null default 'open' check (status in ('open','active','completed','cancelled')),
  created_at timestamptz not null default now(),
  check (array_length(payout_percentages, 1) > 0)
);

create or replace function public.validate_payout_percentages()
returns trigger language plpgsql as $$
begin
  if coalesce((select sum(x) from unnest(new.payout_percentages) as x), 0) <> 100 then
    raise exception 'Payout percentages must total 100';
  end if;
  if exists (select 1 from unnest(new.payout_percentages) as x where x < 0) then
    raise exception 'Payout percentages cannot be negative';
  end if;
  return new;
end;
$$;

drop trigger if exists validate_payout_percentages on public.pots;
create trigger validate_payout_percentages
before insert or update of payout_percentages on public.pots
for each row execute function public.validate_payout_percentages();

create table if not exists public.pot_entries (
  id uuid primary key default gen_random_uuid(),
  pot_id uuid not null references public.pots(id) on delete cascade,
  participant_id uuid not null references public.event_participants(id) on delete cascade,
  payment_status text not null default 'pending' check (payment_status in ('pending','paid','refunded','waived')),
  created_at timestamptz not null default now(),
  unique (pot_id, participant_id)
);

create table if not exists public.game_scores (
  id uuid primary key default gen_random_uuid(),
  entry_id uuid not null references public.pot_entries(id) on delete cascade,
  game_number integer not null check (game_number between 1 and 12),
  score integer not null check (score between 0 and 300),
  updated_by uuid references auth.users(id),
  updated_at timestamptz not null default now(),
  unique (entry_id, game_number)
);

create table if not exists public.payouts (
  id uuid primary key default gen_random_uuid(),
  pot_id uuid not null references public.pots(id) on delete cascade,
  entry_id uuid not null references public.pot_entries(id) on delete cascade,
  place integer not null check (place > 0),
  amount_cents integer not null check (amount_cents >= 0),
  status text not null default 'unpaid' check (status in ('unpaid','paid','void')),
  finalized_at timestamptz,
  created_at timestamptz not null default now()
);

create table if not exists public.audit_logs (
  id bigint generated always as identity primary key,
  actor_id uuid references auth.users(id),
  entity_type text not null,
  entity_id uuid not null,
  action text not null,
  before_data jsonb,
  after_data jsonb,
  created_at timestamptz not null default now()
);

create or replace function public.is_org_member(org_id uuid)
returns boolean language sql stable security definer set search_path = public
as $$
  select exists (
    select 1 from public.organization_members m
    where m.organization_id = org_id and m.user_id = auth.uid()
  );
$$;

alter table public.profiles enable row level security;
alter table public.organizations enable row level security;
alter table public.organization_members enable row level security;
alter table public.events enable row level security;
alter table public.event_participants enable row level security;
alter table public.pots enable row level security;
alter table public.pot_entries enable row level security;
alter table public.game_scores enable row level security;
alter table public.payouts enable row level security;
alter table public.audit_logs enable row level security;

create policy "profiles self read" on public.profiles for select using (id = auth.uid());
create policy "profiles self insert" on public.profiles for insert with check (id = auth.uid());
create policy "profiles self update" on public.profiles for update using (id = auth.uid());

create policy "org members read org" on public.organizations for select using (public.is_org_member(id) or owner_id = auth.uid());
create policy "org owner create" on public.organizations for insert with check (owner_id = auth.uid());
create policy "org owner update" on public.organizations for update using (owner_id = auth.uid());

create policy "members read same org" on public.organization_members for select using (public.is_org_member(organization_id));
create policy "members owner manage" on public.organization_members for all using (
  exists(select 1 from public.organizations o where o.id = organization_id and o.owner_id = auth.uid())
) with check (
  exists(select 1 from public.organizations o where o.id = organization_id and o.owner_id = auth.uid())
);

create policy "events members read" on public.events for select using (public.is_org_member(organization_id));
create policy "events organizers insert" on public.events for insert with check (public.is_org_member(organization_id) and created_by = auth.uid());
create policy "events organizers update" on public.events for update using (public.is_org_member(organization_id));

create policy "participants event members" on public.event_participants for all using (
  exists(select 1 from public.events e where e.id = event_id and public.is_org_member(e.organization_id))
) with check (
  exists(select 1 from public.events e where e.id = event_id and public.is_org_member(e.organization_id))
);

create policy "pots event members" on public.pots for all using (
  exists(select 1 from public.events e where e.id = event_id and public.is_org_member(e.organization_id))
) with check (
  exists(select 1 from public.events e where e.id = event_id and public.is_org_member(e.organization_id))
);

create policy "entries pot members" on public.pot_entries for all using (
  exists(select 1 from public.pots p join public.events e on e.id = p.event_id where p.id = pot_id and public.is_org_member(e.organization_id))
) with check (
  exists(select 1 from public.pots p join public.events e on e.id = p.event_id where p.id = pot_id and public.is_org_member(e.organization_id))
);

create policy "scores pot members" on public.game_scores for all using (
  exists(select 1 from public.pot_entries pe join public.pots p on p.id = pe.pot_id join public.events e on e.id = p.event_id where pe.id = entry_id and public.is_org_member(e.organization_id))
) with check (
  exists(select 1 from public.pot_entries pe join public.pots p on p.id = pe.pot_id join public.events e on e.id = p.event_id where pe.id = entry_id and public.is_org_member(e.organization_id))
);

create policy "payouts pot members" on public.payouts for all using (
  exists(select 1 from public.pots p join public.events e on e.id = p.event_id where p.id = pot_id and public.is_org_member(e.organization_id))
) with check (
  exists(select 1 from public.pots p join public.events e on e.id = p.event_id where p.id = pot_id and public.is_org_member(e.organization_id))
);

create policy "audit org members read" on public.audit_logs for select using (
  entity_type = 'event' and exists(select 1 from public.events e where e.id = entity_id and public.is_org_member(e.organization_id))
);


create or replace function public.add_org_owner_membership()
returns trigger language plpgsql security definer set search_path = public
as $$
begin
  insert into public.organization_members (organization_id, user_id, role)
  values (new.id, new.owner_id, 'owner')
  on conflict do nothing;
  return new;
end;
$$;

drop trigger if exists organization_owner_membership on public.organizations;
create trigger organization_owner_membership
after insert on public.organizations
for each row execute function public.add_org_owner_membership();
