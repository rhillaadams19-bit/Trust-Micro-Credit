-- TRUST MICRO-CREDIT: compatibility migration for the database already created
-- by the earlier setup steps in this project. Preserves existing rows.
begin;
create extension if not exists pgcrypto;

-- Complete customer fields expected by the website.
alter table public.customers add column if not exists email text;
alter table public.customers add column if not exists status text not null default 'active';

-- Keep the original transaction columns (type, amount, description, created_at).
-- Add the website-facing aliases and metadata without dropping existing data.
alter table public.transactions add column if not exists transaction_type text;
alter table public.transactions add column if not exists reference text;
alter table public.transactions add column if not exists channel text not null default 'cash';
alter table public.transactions add column if not exists status text not null default 'completed';
alter table public.transactions add column if not exists external_ref text;
alter table public.transactions add column if not exists recorded_by uuid references public.profiles(id) on delete set null;
alter table public.transactions add column if not exists customer_id uuid references public.customers(id) on delete set null;

update public.transactions
set transaction_type = lower(coalesce(transaction_type, type, 'deposit'))
where transaction_type is null;
update public.transactions
set reference = 'TMC-' || upper(substr(replace(id::text, '-', ''), 1, 12))
where reference is null;

alter table public.transactions alter column transaction_type set default 'deposit';
alter table public.transactions alter column reference set default ('TMC-' || upper(substr(replace(gen_random_uuid()::text, '-', ''), 1, 12)));
create unique index if not exists transactions_reference_unique on public.transactions(reference);
create unique index if not exists transactions_external_ref_unique on public.transactions(external_ref) where external_ref is not null;
create index if not exists transactions_customer_created_idx on public.transactions(customer_id, created_at desc);

-- Include user_id so a signed-in customer can load only their own account.
create or replace view public.customer_balances with (security_invoker = true) as
select c.id as customer_id,
       c.account_number,
       c.full_name,
       coalesce(sum(case
         when t.status = 'completed' and lower(coalesce(t.transaction_type, t.type)) = 'deposit' then t.amount
         when t.status = 'completed' and lower(coalesce(t.transaction_type, t.type)) = 'withdrawal' then -t.amount
         else 0 end), 0)::numeric(14,2) as balance,
       c.user_id,
       c.phone,
       c.email,
       c.status,
       c.created_at
from public.customers c
left join public.transactions t on t.customer_id = c.id
group by c.id, c.account_number, c.full_name, c.user_id, c.phone, c.email, c.status, c.created_at;

create or replace function public.admin_record_transaction(
  p_account_number text,
  p_type text,
  p_amount numeric,
  p_channel text,
  p_description text default null
) returns text
language plpgsql security definer set search_path = public
as $$
declare
  c public.customers%rowtype;
  bal numeric;
  new_ref text;
begin
  if not public.current_staff() then raise exception 'Not authorised'; end if;
  if p_type not in ('deposit','withdrawal') or p_amount is null or p_amount <= 0 then
    raise exception 'Invalid transaction';
  end if;
  if p_channel not in ('cash','bank_transfer') then raise exception 'Unsupported staff channel'; end if;
  select * into c from public.customers
   where upper(account_number) = upper(trim(p_account_number)) and status = 'active'
   for update;
  if not found then raise exception 'Active customer account not found'; end if;
  select coalesce(sum(case when transaction_type='deposit' then amount
                           when transaction_type='withdrawal' then -amount else 0 end),0)
    into bal from public.transactions where customer_id=c.id and status='completed';
  if p_type='withdrawal' and p_amount > bal then raise exception 'Insufficient savings balance'; end if;
  insert into public.transactions
    (customer_id, type, transaction_type, amount, channel, status, description, recorded_by, reference)
  values
    (c.id, p_type, p_type, p_amount, p_channel, 'completed',
     coalesce(p_description, 'Staff recorded transaction'), auth.uid(),
     'TMC-' || upper(substr(replace(gen_random_uuid()::text, '-', ''), 1, 12)))
  returning reference into new_ref;
  return new_ref;
end;
$$;

create or replace function public.admin_create_customer(
  p_full_name text,
  p_phone text,
  p_email text default null
) returns text
language plpgsql security definer set search_path = public
as $$
declare new_account text;
begin
  if not public.current_staff() then raise exception 'Not authorised'; end if;
  if length(trim(coalesce(p_full_name,''))) < 2 or length(trim(coalesce(p_phone,''))) < 7 then
    raise exception 'Enter a valid customer name and phone';
  end if;
  -- The existing account-number default/sequence supplies the account number.
  insert into public.customers(full_name, phone, email)
  values(trim(p_full_name), trim(p_phone), nullif(trim(coalesce(p_email,'')),''))
  returning account_number into new_account;
  return new_account;
end;
$$;

alter table public.profiles enable row level security;
alter table public.customers enable row level security;
alter table public.transactions enable row level security;

grant usage on schema public to authenticated;
grant select on public.profiles, public.customers, public.transactions, public.customer_balances to authenticated;
grant execute on function public.current_staff() to authenticated;
grant execute on function public.admin_record_transaction(text,text,numeric,text,text) to authenticated;
grant execute on function public.admin_create_customer(text,text,text) to authenticated;
commit;

-- Existing policies from the previous setup remain in place. Do not add public
-- insert/update access to the ledger; use the staff-only RPC functions above.
