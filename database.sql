-- StockFroid database schema for Supabase
create extension if not exists pgcrypto;
create table if not exists public.profiles (
 id uuid primary key references auth.users(id) on delete cascade,
 full_name text not null default '',
 role text not null default 'Magasinier' check (role in ('Admin','Magasinier','Responsable','Consultation')),
 created_at timestamptz not null default now()
);
create table if not exists public.pallets (
 id uuid primary key default gen_random_uuid(),
 code text not null unique,
 product text not null,
 presentation text not null check (presentation in ('Entier','Découpé')),
 lot text not null,
 room text not null default '',
 initial_cartons integer not null check (initial_cartons > 0),
 carton_weight integer not null check (carton_weight in (10,12,20)),
 entry_date date not null default current_date,
 created_by uuid references auth.users(id),
 created_at timestamptz not null default now()
);
create table if not exists public.movements (
 id uuid primary key default gen_random_uuid(),
 pallet_id uuid not null references public.pallets(id),
 type text not null check (type in ('IN','OUT')),
 cartons integer not null check (cartons > 0),
 user_id uuid references auth.users(id),
 user_email text not null default '',
 note text not null default '',
 created_at timestamptz not null default now()
);
create or replace function public.current_role() returns text language sql stable security definer set search_path=public as $$ select role from profiles where id=auth.uid() $$;
alter table public.profiles enable row level security;
alter table public.pallets enable row level security;
alter table public.movements enable row level security;
create policy "profiles read authenticated" on public.profiles for select to authenticated using (true);
create policy "profiles admin manage" on public.profiles for all to authenticated using (public.current_role()='Admin') with check (public.current_role()='Admin');
create policy "pallets read authenticated" on public.pallets for select to authenticated using (true);
create policy "pallets insert operators" on public.pallets for insert to authenticated with check (public.current_role() in ('Admin','Magasinier'));
create policy "pallets update admin operators" on public.pallets for update to authenticated using (public.current_role() in ('Admin','Magasinier')) with check (public.current_role() in ('Admin','Magasinier'));
create policy "pallets delete admin" on public.pallets for delete to authenticated using (public.current_role()='Admin');
create policy "movements read authenticated" on public.movements for select to authenticated using (true);
create policy "movements insert operators" on public.movements for insert to authenticated with check (public.current_role() in ('Admin','Magasinier'));
-- Create each login in Supabase Auth, then add matching profile row. First profile must be Admin.
