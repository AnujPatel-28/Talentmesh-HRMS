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
  select exists (
    select 1
    from auth.users u
    where u.id = auth.uid()
      and coalesce(u.metadata ->> 'role', '') = 'hr'
  );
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

create table if not exists public.hr_policies (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  description text,
  file_url text not null,
  file_name text,
  uploaded_by uuid references public.employees(id) on delete set null,
  visible_to text not null default 'all' check (visible_to in ('all','hr_only','department-specific')),
  department_filter text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.tasks (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  description text,
  assigned_to uuid not null references public.employees(id) on delete cascade,
  assigned_by uuid not null references public.employees(id) on delete restrict,
  department_filter text,
  priority text not null default 'medium' check (priority in ('low','medium','high','urgent')),
  due_date date,
  due_time time,
  status text not null default 'assigned' check (status in ('assigned','in_progress','submitted','approved','rejected')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.task_submissions (
  id uuid primary key default gen_random_uuid(),
  task_id uuid not null references public.tasks(id) on delete cascade,
  employee_id uuid not null references public.employees(id) on delete cascade,
  notes text,
  attachment_url text,
  attachment_name text,
  submitted_at timestamptz not null default now(),
  reviewed_by uuid references public.employees(id) on delete set null,
  reviewed_at timestamptz,
  review_notes text,
  status text not null default 'pending' check (status in ('pending','approved','rejected'))
);

create table if not exists public.calendar_events (
  id uuid primary key default gen_random_uuid(),
  employee_id uuid not null references public.employees(id) on delete cascade,
  date date not null,
  type text check (type in ('green','red','absent','leave','holiday')),
  task_id uuid references public.tasks(id) on delete set null,
  notes text,
  created_at timestamptz not null default now(),
  unique (employee_id, date)
);

create table if not exists public.chat_messages (
  id uuid primary key default gen_random_uuid(),
  sender_id uuid not null references public.employees(id) on delete cascade,
  channel text not null check (channel in ('general','sales','dev','marketing','operations','design','announcements')),
  content text not null,
  attachment_url text,
  attachment_name text,
  is_deleted boolean not null default false,
  created_at timestamptz not null default now()
);

create table if not exists public.notifications (
  id uuid primary key default gen_random_uuid(),
  employee_id uuid not null references public.employees(id) on delete cascade,
  title text not null,
  body text not null,
  type text check (type in ('task_assigned','task_approved','task_rejected','leave_approved','leave_rejected','punch_unlock','new_policy','general')),
  reference_id uuid,
  is_read boolean not null default false,
  created_at timestamptz not null default now()
);

create index if not exists idx_employees_user_id on public.employees(user_id);
create index if not exists idx_employees_department on public.employees(department);
create index if not exists idx_attendance_employee_date on public.attendance(employee_id, date desc);
create index if not exists idx_leaves_employee_dates on public.leaves(employee_id, start_date, end_date);
create index if not exists idx_tasks_assigned_to_status on public.tasks(assigned_to, status);
create index if not exists idx_task_submissions_task_employee on public.task_submissions(task_id, employee_id);
create index if not exists idx_calendar_events_employee_date on public.calendar_events(employee_id, date desc);
create index if not exists idx_chat_messages_channel_created_at on public.chat_messages(channel, created_at desc);
create index if not exists idx_notifications_employee_read on public.notifications(employee_id, is_read, created_at desc);

create or replace trigger set_employees_updated_at
before update on public.employees
for each row execute function public.set_updated_at();

create or replace trigger set_hr_policies_updated_at
before update on public.hr_policies
for each row execute function public.set_updated_at();

create or replace trigger set_tasks_updated_at
before update on public.tasks
for each row execute function public.set_updated_at();

alter table public.employees enable row level security;
alter table public.attendance enable row level security;
alter table public.leaves enable row level security;
alter table public.holidays enable row level security;
alter table public.hr_policies enable row level security;
alter table public.tasks enable row level security;
alter table public.task_submissions enable row level security;
alter table public.calendar_events enable row level security;
alter table public.chat_messages enable row level security;
alter table public.notifications enable row level security;

create policy employees_hr_all on public.employees
for all to authenticated
using (public.is_hr_user())
with check (public.is_hr_user());

create policy employees_self_select on public.employees
for select to authenticated
using (user_id = auth.uid());

create policy employees_self_update on public.employees
for update to authenticated
using (user_id = auth.uid())
with check (user_id = auth.uid());

create policy attendance_hr_all on public.attendance
for all to authenticated
using (public.is_hr_user())
with check (public.is_hr_user());

create policy attendance_self_read on public.attendance
for select to authenticated
using (employee_id = public.current_employee_id());

create policy attendance_self_write on public.attendance
for insert to authenticated
with check (employee_id = public.current_employee_id());

create policy attendance_self_update on public.attendance
for update to authenticated
using (employee_id = public.current_employee_id())
with check (employee_id = public.current_employee_id());

create policy leaves_hr_all on public.leaves
for all to authenticated
using (public.is_hr_user())
with check (public.is_hr_user());

create policy leaves_self_read on public.leaves
for select to authenticated
using (employee_id = public.current_employee_id());

create policy leaves_self_insert on public.leaves
for insert to authenticated
with check (employee_id = public.current_employee_id());

create policy holidays_all_read on public.holidays
for select to authenticated
using (true);

create policy holidays_hr_write on public.holidays
for all to authenticated
using (public.is_hr_user())
with check (public.is_hr_user());

create policy policies_hr_all on public.hr_policies
for all to authenticated
using (public.is_hr_user())
with check (public.is_hr_user());

create policy policies_visible_to_all on public.hr_policies
for select to authenticated
using (
  visible_to = 'all'
  or (visible_to = 'department-specific' and department_filter is not null and exists (
    select 1 from public.employees e
    where e.user_id = auth.uid()
      and e.department = hr_policies.department_filter
  ))
);

create policy tasks_hr_all on public.tasks
for all to authenticated
using (public.is_hr_user())
with check (public.is_hr_user());

create policy tasks_self_read on public.tasks
for select to authenticated
using (assigned_to = public.current_employee_id());

create policy tasks_self_update on public.tasks
for update to authenticated
using (assigned_to = public.current_employee_id())
with check (assigned_to = public.current_employee_id());

create policy task_submissions_hr_all on public.task_submissions
for all to authenticated
using (public.is_hr_user())
with check (public.is_hr_user());

create policy task_submissions_self_rw on public.task_submissions
for all to authenticated
using (employee_id = public.current_employee_id())
with check (employee_id = public.current_employee_id());

create policy calendar_events_hr_all on public.calendar_events
for all to authenticated
using (public.is_hr_user())
with check (public.is_hr_user());

create policy calendar_events_self_rw on public.calendar_events
for all to authenticated
using (employee_id = public.current_employee_id())
with check (employee_id = public.current_employee_id());

create policy chat_messages_hr_all on public.chat_messages
for all to authenticated
using (public.is_hr_user())
with check (public.is_hr_user());

create policy chat_messages_self_rw on public.chat_messages
for all to authenticated
using (sender_id = public.current_employee_id())
with check (sender_id = public.current_employee_id());

create policy notifications_hr_all on public.notifications
for all to authenticated
using (public.is_hr_user())
with check (public.is_hr_user());

create policy notifications_self_rw on public.notifications
for all to authenticated
using (employee_id = public.current_employee_id())
with check (employee_id = public.current_employee_id());
