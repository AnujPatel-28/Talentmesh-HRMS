create extension if not exists pgcrypto;

create or replace function public.set_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

create table if not exists public.employees (
  id uuid primary key default gen_random_uuid(),
  user_id uuid unique references auth.users(id) on delete set null,
  full_name text not null,
  email text not null unique,
  phone text,
  date_of_birth date,
  gender text,
  address text,
  city text,
  state text,
  pincode text,
  department text check (department in ('sales','dev','marketing','operations','design','other')),
  designation text,
  employee_code text unique,
  date_of_joining date,
  employment_type text check (employment_type in ('full_time','part_time','contract','intern')),
  status text not null default 'active' check (status in ('active','inactive','terminated')),
  aadhaar_number text,
  pan_number text,
  bank_name text,
  account_number text,
  ifsc_code text,
  emergency_contact_name text,
  emergency_contact_phone text,
  emergency_contact_relation text,
  profile_photo_url text,
  created_by uuid references public.employees(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create or replace function public.current_employee_id()
returns uuid
language sql
stable
security definer
set search_path = public
as $$
  select e.id
  from public.employees e
  where e.user_id = auth.uid()
  limit 1;
$$;

create or replace function public.is_hr_user()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select coalesce((auth.jwt() -> 'app_metadata' ->> 'role'), (auth.jwt() -> 'user_metadata' ->> 'role'), '') = 'hr';
$$;

create table if not exists public.attendance (
  id uuid primary key default gen_random_uuid(),
  employee_id uuid not null references public.employees(id) on delete cascade,
  date date not null,
  punch_in timestamptz,
  punch_out timestamptz,
  punch_out_allowed boolean not null default false,
  punch_in_ip text,
  punch_out_ip text,
  work_hours numeric,
  status text not null default 'present' check (status in ('present','absent','half_day','on_leave')),
  notes text,
  created_at timestamptz not null default now(),
  unique (employee_id, date)
);

create table if not exists public.leaves (
  id uuid primary key default gen_random_uuid(),
  employee_id uuid not null references public.employees(id) on delete cascade,
  leave_type text check (leave_type in ('casual','sick','earned','unpaid','maternity','paternity','other')),
  start_date date not null,
  end_date date not null,
  total_days integer,
  reason text not null,
  status text not null default 'pending' check (status in ('pending','approved','rejected')),
  reviewed_by uuid references public.employees(id) on delete set null,
  reviewed_at timestamptz,
  rejection_reason text,
  applied_at timestamptz not null default now(),
  check (end_date >= start_date)
);

create table if not exists public.holidays (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  date date not null unique,
  type text check (type in ('national','company','optional')),
  description text,
  created_at timestamptz not null default now()
);
