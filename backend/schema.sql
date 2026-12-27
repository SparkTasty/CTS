-- CTS MVP schema for Supabase Postgres
create extension if not exists pgcrypto;

create type user_role as enum ('client','owner','partner','staff');
create type job_status as enum ('lead','quoted','paid','onboarding','documents_pending','with_partner','in_progress','waiting_client','completed','cancelled');
create type payment_status as enum ('pending','paid','failed','refunded','cancelled');

create table profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  role user_role not null default 'client',
  full_name text,
  email text not null,
  phone text,
  created_at timestamptz not null default now()
);

create table companies (
  id uuid primary key default gen_random_uuid(),
  legal_name text,
  proposed_names text[] default '{}',
  uen text,
  business_activity text,
  registered_address text,
  incorporation_date date,
  financial_year_end date,
  gst_registered boolean not null default false,
  created_at timestamptz not null default now()
);

create table company_members (
  company_id uuid references companies(id) on delete cascade,
  user_id uuid references profiles(id) on delete cascade,
  member_role text not null default 'client',
  primary key (company_id, user_id)
);

create table leads (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  email text not null,
  phone text,
  service text not null,
  quote_amount numeric(12,2),
  source text,
  status text not null default 'new',
  created_at timestamptz not null default now()
);

create table orders (
  id uuid primary key default gen_random_uuid(),
  company_id uuid references companies(id),
  client_id uuid references profiles(id),
  service text not null,
  plan text,
  amount numeric(12,2) not null,
  currency text not null default 'SGD',
  partner_cost numeric(12,2),
  status job_status not null default 'quoted',
  stripe_customer_id text,
  stripe_subscription_id text,
  created_at timestamptz not null default now()
);

create table payments (
  id uuid primary key default gen_random_uuid(),
  order_id uuid references orders(id) on delete cascade,
  amount numeric(12,2) not null,
  currency text not null default 'SGD',
  status payment_status not null default 'pending',
  stripe_payment_intent_id text unique,
  paid_at timestamptz,
  created_at timestamptz not null default now()
);

create table jobs (
  id uuid primary key default gen_random_uuid(),
  order_id uuid references orders(id) on delete cascade,
  company_id uuid references companies(id),
  job_type text not null,
  status job_status not null default 'onboarding',
  partner_id uuid references profiles(id),
  partner_access_expires_at timestamptz,
  due_date date,
  notes text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table documents (
  id uuid primary key default gen_random_uuid(),
  company_id uuid references companies(id) on delete cascade,
  job_id uuid references jobs(id) on delete set null,
  uploaded_by uuid references profiles(id),
  doc_type text not null,
  storage_path text not null,
  file_name text not null,
  status text not null default 'received',
  created_at timestamptz not null default now()
);

create table deadlines (
  id uuid primary key default gen_random_uuid(),
  company_id uuid references companies(id) on delete cascade,
  title text not null,
  authority text,
  due_date date not null,
  status text not null default 'upcoming',
  reminder_days int[] default '{30,14,7,1}',
  created_at timestamptz not null default now()
);

create table messages (
  id uuid primary key default gen_random_uuid(),
  company_id uuid references companies(id) on delete cascade,
  sender_id uuid references profiles(id),
  body text not null,
  created_at timestamptz not null default now()
);

create table audit_logs (
  id uuid primary key default gen_random_uuid(),
  actor_id uuid references profiles(id),
  action text not null,
  entity text,
  entity_id uuid,
  metadata jsonb default '{}',
  created_at timestamptz not null default now()
);

-- Row level security: enable everywhere; policies are tightened per role in deployment.
alter table profiles enable row level security;
alter table companies enable row level security;
alter table company_members enable row level security;
alter table leads enable row level security;
alter table orders enable row level security;
alter table payments enable row level security;
alter table jobs enable row level security;
alter table documents enable row level security;
alter table deadlines enable row level security;
alter table messages enable row level security;
alter table audit_logs enable row level security;

create or replace function is_owner() returns boolean language sql stable as $$
  select exists(select 1 from profiles where id = auth.uid() and role = 'owner');
$$;

create policy "owner all profiles" on profiles for all using (is_owner()) with check (is_owner());
create policy "own profile" on profiles for select using (id = auth.uid());
create policy "owner all companies" on companies for all using (is_owner()) with check (is_owner());
create policy "member companies" on companies for select using (
  exists(select 1 from company_members where company_id = companies.id and user_id = auth.uid())
);
create policy "owner all orders" on orders for all using (is_owner()) with check (is_owner());
create policy "client own orders" on orders for select using (client_id = auth.uid());
create policy "owner all jobs" on jobs for all using (is_owner()) with check (is_owner());
create policy "partner assigned jobs" on jobs for select using (
  partner_id = auth.uid() and (partner_access_expires_at is null or partner_access_expires_at > now())
);
create policy "owner all documents" on documents for all using (is_owner()) with check (is_owner());
create policy "member documents" on documents for select using (
  exists(select 1 from company_members where company_id = documents.company_id and user_id = auth.uid())
);
