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
