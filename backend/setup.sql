create extension if not exists pgcrypto;
create table if not exists profiles(id uuid primary key references auth.users(id) on delete cascade,email text,role text default 'client',created_at timestamptz default now());
create table if not exists companies(id uuid primary key default gen_random_uuid(),legal_name text,uen text,client_name text,email text,phone text,package text,payment_status text default 'unpaid',stage text default 'lead',registered_address text,ssic1 text,ssic2 text,share_currency text default 'SGD',share_capital text,shares text,fye date,agm date,annual_return date,start_date date,notes text,created_at timestamptz default now());
create table if not exists company_members(company_id uuid references companies(id) on delete cascade,user_id uuid references auth.users(id) on delete cascade,primary key(company_id,user_id));
create table if not exists documents(id uuid primary key default gen_random_uuid(),company_id uuid references companies(id) on delete cascade,uploaded_by uuid references auth.users(id),doc_type text,file_name text,storage_path text,month text,status text default 'received',created_at timestamptz default now());
create table if not exists tasks(id uuid primary key default gen_random_uuid(),title text,due_date date,done boolean default false,created_at timestamptz default now());
create table if not exists change_requests(id uuid primary key default gen_random_uuid(),company_id uuid references companies(id) on delete cascade,description text,fee numeric,status text default 'waiting_payment',created_at timestamptz default now());
alter table profiles enable row level security;alter table companies enable row level security;alter table company_members enable row level security;alter table documents enable row level security;alter table tasks enable row level security;alter table change_requests enable row level security;
create or replace function is_staff() returns boolean language sql security definer as $$select exists(select 1 from profiles where id=auth.uid() and role in ('master','staff','partner'))$$;
create or replace function is_master() returns boolean language sql security definer as $$select exists(select 1 from profiles where id=auth.uid() and role='master')$$;
create or replace function is_member(cid uuid) returns boolean language sql security definer as $$select exists(select 1 from company_members where company_id=cid and user_id=auth.uid())$$;
drop policy if exists p_profiles on profiles;create policy p_profiles on profiles for all using(id=auth.uid() or is_staff()) with check(id=auth.uid() or is_master());
drop policy if exists p_companies on companies;create policy p_companies on companies for all using(is_staff() or is_member(id)) with check(is_master() or is_member(id));
drop policy if exists p_members on company_members;create policy p_members on company_members for all using(is_staff() or user_id=auth.uid()) with check(is_master());
drop policy if exists p_documents on documents;create policy p_documents on documents for all using(is_staff() or is_member(company_id)) with check(is_staff() or is_member(company_id));
drop policy if exists p_tasks on tasks;create policy p_tasks on tasks for all using(is_staff()) with check(is_staff());
drop policy if exists p_changes on change_requests;create policy p_changes on change_requests for all using(is_staff() or is_member(company_id)) with check(is_master() or is_member(company_id));
insert into storage.buckets(id,name,public) values('documents','documents',false) on conflict(id) do nothing;
drop policy if exists p_storage_read on storage.objects;create policy p_storage_read on storage.objects for select using(bucket_id='documents' and (is_staff() or is_member((split_part(name,'/',2))::uuid)));
drop policy if exists p_storage_insert on storage.objects;create policy p_storage_insert on storage.objects for insert with check(bucket_id='documents' and (is_staff() or is_member((split_part(name,'/',2))::uuid)));
drop policy if exists p_storage_update on storage.objects;create policy p_storage_update on storage.objects for update using(bucket_id='documents' and (is_staff() or is_member((split_part(name,'/',2))::uuid)));
create table if not exists products(id uuid primary key default gen_random_uuid(),name text not null,description text,price numeric not null,billing text default 'one-time',category text,active boolean default true,sort int default 0,created_at timestamptz default now());
create table if not exists orders(id uuid primary key default gen_random_uuid(),company_id uuid references companies(id),product_id uuid references products(id),customer_email text,amount numeric,status text default 'unpaid',created_at timestamptz default now());
alter table products enable row level security;alter table orders enable row level security;
drop policy if exists p_products_read on products;create policy p_products_read on products for select using(active=true or is_staff());
drop policy if exists p_products_write on products;create policy p_products_write on products for all using(is_master()) with check(is_master());
drop policy if exists p_orders on orders;create policy p_orders on orders for all using(is_staff() or customer_email=(auth.jwt()->>'email')) with check(true);
insert into products(name,description,price,billing,category,sort) select * from (values
('Registration','Register your company',600,'one-time','Incorporation',1),
('Incorporation Essentials','Company setup pack',990,'one-time','Incorporation',2),
('Compliance Plus','Secretary + address + AGM',1990,'yearly','Compliance',3),
('Global Founder','Foreign founder setup',2990,'one-time','Incorporation',4),
('Accounting Starter','Monthly accounting',129,'monthly','Accounting',5),
('Accounting Growth','Monthly accounting',249,'monthly','Accounting',6),
('Accounting Pro','Monthly accounting',449,'monthly','Accounting',7),
('Registered Address','Use our address',80,'add-on','Compliance',8)) v where not exists(select 1 from products);
create table if not exists product_offers(id uuid primary key default gen_random_uuid(),product_id uuid references products(id) on delete cascade,email text not null,custom_price numeric,message text,status text default 'sent',created_at timestamptz default now());
alter table product_offers enable row level security;
drop policy if exists p_offers on product_offers;create policy p_offers on product_offers for all using(is_staff() or email=(auth.jwt()->>'email')) with check(is_master());
create table if not exists admin_activity(id uuid primary key default gen_random_uuid(),user_id uuid,email text,role text,action text,detail text,created_at timestamptz default now());
create table if not exists admin_presence(user_id uuid primary key,email text,role text,last_seen timestamptz default now(),page text);
alter table admin_activity enable row level security;alter table admin_presence enable row level security;
drop policy if exists p_activity on admin_activity;create policy p_activity on admin_activity for all using(is_master() or user_id=auth.uid()) with check(auth.role()='authenticated');
drop policy if exists p_presence on admin_presence;create policy p_presence on admin_presence for all using(is_master() or user_id=auth.uid()) with check(user_id=auth.uid());
create table if not exists notifications(id uuid primary key default gen_random_uuid(),email text,role text,type text,title text,detail text,link text,is_read boolean default false,created_at timestamptz default now());
alter table notifications enable row level security;
drop policy if exists p_notifications on notifications;create policy p_notifications on notifications for all using(is_staff() or email=(auth.jwt()->>'email')) with check(true);
