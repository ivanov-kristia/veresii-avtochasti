-- Изпълни целия файл в Supabase → SQL Editor → New query.
create extension if not exists pgcrypto;

create table if not exists public.customers (
  id uuid primary key default gen_random_uuid(),
  kind text not null check (kind in ('private','company')),
  name text not null,
  phone text,
  eik text,
  contact_person text,
  notes text,
  created_at timestamptz not null default now()
);

create table if not exists public.entries (
  id uuid primary key default gen_random_uuid(),
  customer_id uuid not null references public.customers(id) on delete cascade,
  entry_type text not null check (entry_type in ('debt','payment')),
  amount numeric(12,2) not null check (amount > 0),
  note text,
  created_at timestamptz not null default now(),
  created_by uuid references auth.users(id)
);

create index if not exists entries_customer_created_idx
  on public.entries(customer_id, created_at desc);

alter table public.customers enable row level security;
alter table public.entries enable row level security;

-- Само влезли потребители имат достъп. За един общ профил създай само един потребител.
drop policy if exists "authenticated customers access" on public.customers;
create policy "authenticated customers access" on public.customers
  for all to authenticated using (true) with check (true);

drop policy if exists "authenticated entries access" on public.entries;
create policy "authenticated entries access" on public.entries
  for all to authenticated using (true) with check (true);

-- Включване на realtime за незабавно обновяване на двата компютъра.
do $$ begin
  alter publication supabase_realtime add table public.customers;
exception when duplicate_object then null;
when undefined_object then null;
end $$;
do $$ begin
  alter publication supabase_realtime add table public.entries;
exception when duplicate_object then null;
when undefined_object then null;
end $$;