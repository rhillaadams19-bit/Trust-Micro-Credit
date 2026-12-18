-- Trust Micro-Credit production-oriented starter schema.
-- Run once in Supabase SQL Editor. Review licensing, privacy and security before real funds.
begin;
create extension if not exists pgcrypto;
create sequence if not exists public.tmc_account_seq start 1;

create table if not exists public.profiles(
 id uuid primary key references auth.users(id) on delete cascade,
 full_name text not null,
 phone text,
 role text not null default 'customer' check(role in ('customer','staff','admin')),
 created_at timestamptz not null default now()
);
create table if not exists public.customers(
 id uuid primary key default gen_random_uuid(),
 user_id uuid unique references auth.users(id) on delete set null,
 account_number text not null unique,
 full_name text not null,
 phone text not null,
 email text,
 status text not null default 'active' check(status in ('active','suspended','closed')),
 created_at timestamptz not null default now()
);
alter table public.profiles add column if not exists phone text;
alter table public.customers add column if not exists user_id uuid unique references auth.users(id) on delete set null;

create table if not exists public.transactions(
 id uuid primary key default gen_random_uuid(),
 reference text not null unique default ('TMT-'||upper(substr(replace(gen_random_uuid()::text,'-',''),1,12))),
 customer_id uuid not null references public.customers(id),
 transaction_type text not null check(transaction_type in ('deposit','withdrawal')),
 amount numeric(14,2) not null check(amount>0),
 channel text not null check(channel in ('cash','bank_transfer','mtn_momo','telecel_cash','at_money')),
 status text not null default 'completed' check(status in ('pending','completed','failed','reversed')),
 external_reference text unique,
 recorded_by uuid references auth.users(id),
 description text,
 created_at timestamptz not null default now(),
 verified_at timestamptz
);
alter table public.transactions alter column reference set default ('TMT-'||upper(substr(replace(gen_random_uuid()::text,'-',''),1,12)));

create index if not exists customers_user_idx on public.customers(user_id);
create index if not exists transactions_customer_created_idx on public.transactions(customer_id,created_at desc);

create or replace function public.current_staff()
returns boolean language sql stable security definer set search_path=public
as $$ select exists(select 1 from public.profiles where id=auth.uid() and role in ('admin','staff')) $$;

create or replace function public.create_customer_for_auth_user()
returns trigger language plpgsql security definer set search_path=public
as $$
declare nm text; ph text; acct text;
begin
 nm:=coalesce(new.raw_user_meta_data->>'full_name',split_part(new.email,'@',1),'New customer');
 ph:=coalesce(new.raw_user_meta_data->>'phone','');
 insert into public.profiles(id,full_name,phone,role) values(new.id,nm,ph,'customer')
 on conflict(id) do nothing;
 acct:='TMC-'||lpad(nextval('public.tmc_account_seq')::text,6,'0');
 insert into public.customers(user_id,account_number,full_name,phone,email)
 values(new.id,acct,nm,ph,new.email)
 on conflict(user_id) do nothing;
 return new;
end $$;
drop trigger if exists on_auth_user_created_tmc on auth.users;
create trigger on_auth_user_created_tmc after insert on auth.users
for each row execute procedure public.create_customer_for_auth_user();

-- A customer's balance is calculated from completed ledger entries, not browser-supplied values.
create or replace view public.customer_balances with (security_invoker=true) as
select c.id,c.user_id,c.account_number,c.full_name,c.phone,c.email,c.status,c.created_at,
 coalesce(sum(case when t.status='completed' and t.transaction_type='deposit' then t.amount
                   when t.status='completed' and t.transaction_type='withdrawal' then -t.amount
                   else 0 end),0)::numeric(14,2) as balance
from public.customers c left join public.transactions t on t.customer_id=c.id
group by c.id;

create or replace function public.admin_record_transaction(
 p_account_number text,p_type text,p_amount numeric,p_channel text,p_description text default null
) returns text language plpgsql security definer set search_path=public
as $$
declare c public.customers%rowtype; bal numeric; ref text;
begin
 if not public.current_staff() then raise exception 'Not authorised'; end if;
 if p_type not in ('deposit','withdrawal') or p_amount is null or p_amount<=0 then raise exception 'Invalid transaction'; end if;
 if p_channel not in ('cash','bank_transfer') then raise exception 'Unsupported staff channel'; end if;
 select * into c from public.customers where account_number=upper(trim(p_account_number)) and status='active' for update;
 if not found then raise exception 'Active customer account not found'; end if;
 select coalesce(sum(case when transaction_type='deposit' then amount else -amount end),0)
 into bal from public.transactions where customer_id=c.id and status='completed';
 if p_type='withdrawal' and p_amount>bal then raise exception 'Insufficient savings balance'; end if;
 insert into public.transactions(customer_id,transaction_type,amount,channel,status,recorded_by,description,verified_at)
 values(c.id,p_type,p_amount,p_channel,'completed',auth.uid(),coalesce(p_description,'Staff recorded transaction'),now())
 returning reference into ref;
 return ref;
end $$;

create or replace function public.admin_create_customer(p_full_name text,p_phone text,p_email text default null)
returns text language plpgsql security definer set search_path=public
as $$
declare acct text;
begin
 if not public.current_staff() then raise exception 'Not authorised'; end if;
 if length(trim(coalesce(p_full_name,'')))<2 or length(trim(coalesce(p_phone,'')))<7 then raise exception 'Enter a valid customer name and phone'; end if;
 acct:='TMC-'||lpad(nextval('public.tmc_account_seq')::text,6,'0');
 insert into public.customers(account_number,full_name,phone,email)
 values(acct,trim(p_full_name),trim(p_phone),nullif(trim(coalesce(p_email,'')),''));
 return acct;
end $$;

alter table public.profiles enable row level security;
alter table public.customers enable row level security;
alter table public.transactions enable row level security;

drop policy if exists profile_read_self_or_staff on public.profiles;
create policy profile_read_self_or_staff on public.profiles for select to authenticated
using(id=auth.uid() or public.current_staff());
drop policy if exists profile_update_self on public.profiles;
create policy profile_update_self on public.profiles for update to authenticated
using(id=auth.uid()) with check(id=auth.uid() and role='customer');
drop policy if exists customers_read_self_or_staff on public.customers;
create policy customers_read_self_or_staff on public.customers for select to authenticated
using(user_id=auth.uid() or public.current_staff());
drop policy if exists transactions_read_self_or_staff on public.transactions;
create policy transactions_read_self_or_staff on public.transactions for select to authenticated
using(exists(select 1 from public.customers c where c.id=customer_id and c.user_id=auth.uid()) or public.current_staff());

grant select on public.profiles,public.customers,public.transactions to authenticated;
grant select on public.customer_balances to authenticated;
grant execute on function public.admin_record_transaction(text,text,numeric,text,text) to authenticated;
grant execute on function public.admin_create_customer(text,text,text) to authenticated;
commit;

-- AFTER creating your own account, promote only the intended institution administrator:
-- update public.profiles set role='admin' where id='YOUR_AUTH_USER_UUID';
-- Find the UUID in Authentication > Users. Never expose service_role/secret keys in the browser.
