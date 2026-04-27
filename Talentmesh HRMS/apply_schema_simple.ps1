$ErrorActionPreference = 'Stop'

function Run-Sql {
  param([string]$Sql, [string]$Label)
  Write-Host "Running: $Label"
  npx insforge db query $Sql | Out-Host
  if ($LASTEXITCODE -ne 0) {
    throw "Failed: $Label"
  }
}

Run-Sql "create extension if not exists pgcrypto;" "extension"

Run-Sql "create table if not exists public.employees (id uuid primary key default gen_random_uuid(), user_id uuid unique references auth.users(id) on delete set null, full_name text not null, email text not null unique, phone text, date_of_birth date, gender text, address text, city text, state text, pincode text, department text check (department in ('sales','dev','marketing','operations','design','other')), designation text, employee_code text unique, date_of_joining date, employment_type text check (employment_type in ('full_time','part_time','contract','intern')), status text not null default 'active' check (status in ('active','inactive','terminated')), aadhaar_number text, pan_number text, bank_name text, account_number text, ifsc_code text, emergency_contact_name text, emergency_contact_phone text, emergency_contact_relation text, profile_photo_url text, created_by uuid references public.employees(id) on delete set null, created_at timestamptz not null default now(), updated_at timestamptz not null default now());" "employees"

Run-Sql "create table if not exists public.attendance (id uuid primary key default gen_random_uuid(), employee_id uuid not null references public.employees(id) on delete cascade, date date not null, punch_in timestamptz, punch_out timestamptz, punch_out_allowed boolean not null default false, punch_in_ip text, punch_out_ip text, work_hours numeric, status text not null default 'present' check (status in ('present','absent','half_day','on_leave')), notes text, created_at timestamptz not null default now(), unique (employee_id, date));" "attendance"

Run-Sql "create table if not exists public.leaves (id uuid primary key default gen_random_uuid(), employee_id uuid not null references public.employees(id) on delete cascade, leave_type text check (leave_type in ('casual','sick','earned','unpaid','maternity','paternity','other')), start_date date not null, end_date date not null, total_days integer, reason text not null, status text not null default 'pending' check (status in ('pending','approved','rejected')), reviewed_by uuid references public.employees(id) on delete set null, reviewed_at timestamptz, rejection_reason text, applied_at timestamptz not null default now(), check (end_date >= start_date));" "leaves"

Run-Sql "create table if not exists public.holidays (id uuid primary key default gen_random_uuid(), name text not null, date date not null unique, type text check (type in ('national','company','optional')), description text, created_at timestamptz not null default now());" "holidays"

Run-Sql "create table if not exists public.hr_policies (id uuid primary key default gen_random_uuid(), title text not null, description text, file_url text not null, file_name text, uploaded_by uuid references public.employees(id) on delete set null, visible_to text not null default 'all' check (visible_to in ('all','hr_only','department-specific')), department_filter text, created_at timestamptz not null default now(), updated_at timestamptz not null default now());" "hr_policies"

Run-Sql "create table if not exists public.tasks (id uuid primary key default gen_random_uuid(), title text not null, description text, assigned_to uuid not null references public.employees(id) on delete cascade, assigned_by uuid not null references public.employees(id) on delete restrict, department_filter text, priority text not null default 'medium' check (priority in ('low','medium','high','urgent')), due_date date, due_time time, status text not null default 'assigned' check (status in ('assigned','in_progress','submitted','approved','rejected')), created_at timestamptz not null default now(), updated_at timestamptz not null default now());" "tasks"

Run-Sql "create table if not exists public.task_submissions (id uuid primary key default gen_random_uuid(), task_id uuid not null references public.tasks(id) on delete cascade, employee_id uuid not null references public.employees(id) on delete cascade, notes text, attachment_url text, attachment_name text, submitted_at timestamptz not null default now(), reviewed_by uuid references public.employees(id) on delete set null, reviewed_at timestamptz, review_notes text, status text not null default 'pending' check (status in ('pending','approved','rejected')));" "task_submissions"

Run-Sql "create table if not exists public.calendar_events (id uuid primary key default gen_random_uuid(), employee_id uuid not null references public.employees(id) on delete cascade, date date not null, type text check (type in ('green','red','absent','leave','holiday')), task_id uuid references public.tasks(id) on delete set null, notes text, created_at timestamptz not null default now(), unique (employee_id, date));" "calendar_events"

Run-Sql "create table if not exists public.chat_messages (id uuid primary key default gen_random_uuid(), sender_id uuid not null references public.employees(id) on delete cascade, channel text not null check (channel in ('general','sales','dev','marketing','operations','design','announcements')), content text not null, attachment_url text, attachment_name text, is_deleted boolean not null default false, created_at timestamptz not null default now());" "chat_messages"

Run-Sql "create table if not exists public.notifications (id uuid primary key default gen_random_uuid(), employee_id uuid not null references public.employees(id) on delete cascade, title text not null, body text not null, type text check (type in ('task_assigned','task_approved','task_rejected','leave_approved','leave_rejected','punch_unlock','new_policy','general')), reference_id uuid, is_read boolean not null default false, created_at timestamptz not null default now());" "notifications"

Run-Sql "create index if not exists idx_employees_user_id on public.employees(user_id);" "idx_employees_user_id"
Run-Sql "create index if not exists idx_employees_department on public.employees(department);" "idx_employees_department"
Run-Sql "create index if not exists idx_attendance_employee_date on public.attendance(employee_id, date desc);" "idx_attendance_employee_date"
Run-Sql "create index if not exists idx_leaves_employee_dates on public.leaves(employee_id, start_date, end_date);" "idx_leaves_employee_dates"
Run-Sql "create index if not exists idx_tasks_assigned_to_status on public.tasks(assigned_to, status);" "idx_tasks_assigned_to_status"
Run-Sql "create index if not exists idx_task_submissions_task_employee on public.task_submissions(task_id, employee_id);" "idx_task_submissions_task_employee"
Run-Sql "create index if not exists idx_calendar_events_employee_date on public.calendar_events(employee_id, date desc);" "idx_calendar_events_employee_date"
Run-Sql "create index if not exists idx_chat_messages_channel_created_at on public.chat_messages(channel, created_at desc);" "idx_chat_messages_channel_created_at"
Run-Sql "create index if not exists idx_notifications_employee_read on public.notifications(employee_id, is_read, created_at desc);" "idx_notifications_employee_read"

Run-Sql "alter table public.employees enable row level security;" "rls_employees"
Run-Sql "alter table public.attendance enable row level security;" "rls_attendance"
Run-Sql "alter table public.leaves enable row level security;" "rls_leaves"
Run-Sql "alter table public.holidays enable row level security;" "rls_holidays"
Run-Sql "alter table public.hr_policies enable row level security;" "rls_hr_policies"
Run-Sql "alter table public.tasks enable row level security;" "rls_tasks"
Run-Sql "alter table public.task_submissions enable row level security;" "rls_task_submissions"
Run-Sql "alter table public.calendar_events enable row level security;" "rls_calendar_events"
Run-Sql "alter table public.chat_messages enable row level security;" "rls_chat_messages"
Run-Sql "alter table public.notifications enable row level security;" "rls_notifications"

Run-Sql "drop policy if exists employees_hr_all on public.employees;" "drop_policy_employees_hr_all"
Run-Sql "drop policy if exists employees_self_select on public.employees;" "drop_policy_employees_self_select"
Run-Sql "drop policy if exists employees_self_update on public.employees;" "drop_policy_employees_self_update"
Run-Sql "create policy employees_hr_all on public.employees for all to authenticated using (coalesce(auth.jwt()->'app_metadata'->>'role', auth.jwt()->'user_metadata'->>'role', '') = 'hr') with check (coalesce(auth.jwt()->'app_metadata'->>'role', auth.jwt()->'user_metadata'->>'role', '') = 'hr');" "policy_employees_hr_all"
Run-Sql "create policy employees_self_select on public.employees for select to authenticated using (user_id = auth.uid());" "policy_employees_self_select"
Run-Sql "create policy employees_self_update on public.employees for update to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());" "policy_employees_self_update"

Run-Sql "drop policy if exists attendance_hr_all on public.attendance;" "drop_policy_attendance_hr_all"
Run-Sql "drop policy if exists attendance_self_read on public.attendance;" "drop_policy_attendance_self_read"
Run-Sql "drop policy if exists attendance_self_write on public.attendance;" "drop_policy_attendance_self_write"
Run-Sql "drop policy if exists attendance_self_update on public.attendance;" "drop_policy_attendance_self_update"
Run-Sql "create policy attendance_hr_all on public.attendance for all to authenticated using (coalesce(auth.jwt()->'app_metadata'->>'role', auth.jwt()->'user_metadata'->>'role', '') = 'hr') with check (coalesce(auth.jwt()->'app_metadata'->>'role', auth.jwt()->'user_metadata'->>'role', '') = 'hr');" "policy_attendance_hr_all"
Run-Sql "create policy attendance_self_read on public.attendance for select to authenticated using (exists (select 1 from public.employees e where e.id = attendance.employee_id and e.user_id = auth.uid()));" "policy_attendance_self_read"
Run-Sql "create policy attendance_self_write on public.attendance for insert to authenticated with check (exists (select 1 from public.employees e where e.id = attendance.employee_id and e.user_id = auth.uid()));" "policy_attendance_self_write"
Run-Sql "create policy attendance_self_update on public.attendance for update to authenticated using (exists (select 1 from public.employees e where e.id = attendance.employee_id and e.user_id = auth.uid())) with check (exists (select 1 from public.employees e where e.id = attendance.employee_id and e.user_id = auth.uid()));" "policy_attendance_self_update"

Run-Sql "drop policy if exists leaves_hr_all on public.leaves;" "drop_policy_leaves_hr_all"
Run-Sql "drop policy if exists leaves_self_read on public.leaves;" "drop_policy_leaves_self_read"
Run-Sql "drop policy if exists leaves_self_insert on public.leaves;" "drop_policy_leaves_self_insert"
Run-Sql "create policy leaves_hr_all on public.leaves for all to authenticated using (coalesce(auth.jwt()->'app_metadata'->>'role', auth.jwt()->'user_metadata'->>'role', '') = 'hr') with check (coalesce(auth.jwt()->'app_metadata'->>'role', auth.jwt()->'user_metadata'->>'role', '') = 'hr');" "policy_leaves_hr_all"
Run-Sql "create policy leaves_self_read on public.leaves for select to authenticated using (exists (select 1 from public.employees e where e.id = leaves.employee_id and e.user_id = auth.uid()));" "policy_leaves_self_read"
Run-Sql "create policy leaves_self_insert on public.leaves for insert to authenticated with check (exists (select 1 from public.employees e where e.id = leaves.employee_id and e.user_id = auth.uid()));" "policy_leaves_self_insert"

Run-Sql "drop policy if exists holidays_all_read on public.holidays;" "drop_policy_holidays_all_read"
Run-Sql "drop policy if exists holidays_hr_write on public.holidays;" "drop_policy_holidays_hr_write"
Run-Sql "create policy holidays_all_read on public.holidays for select to authenticated using (true);" "policy_holidays_all_read"
Run-Sql "create policy holidays_hr_write on public.holidays for all to authenticated using (coalesce(auth.jwt()->'app_metadata'->>'role', auth.jwt()->'user_metadata'->>'role', '') = 'hr') with check (coalesce(auth.jwt()->'app_metadata'->>'role', auth.jwt()->'user_metadata'->>'role', '') = 'hr');" "policy_holidays_hr_write"

Run-Sql "drop policy if exists policies_hr_all on public.hr_policies;" "drop_policy_policies_hr_all"
Run-Sql "drop policy if exists policies_visible_to_all on public.hr_policies;" "drop_policy_policies_visible_to_all"
Run-Sql "create policy policies_hr_all on public.hr_policies for all to authenticated using (coalesce(auth.jwt()->'app_metadata'->>'role', auth.jwt()->'user_metadata'->>'role', '') = 'hr') with check (coalesce(auth.jwt()->'app_metadata'->>'role', auth.jwt()->'user_metadata'->>'role', '') = 'hr');" "policy_policies_hr_all"
Run-Sql "create policy policies_visible_to_all on public.hr_policies for select to authenticated using (visible_to = 'all' or (visible_to = 'department-specific' and department_filter is not null and exists (select 1 from public.employees e where e.user_id = auth.uid() and e.department = hr_policies.department_filter)));" "policy_policies_visible_to_all"

Run-Sql "drop policy if exists tasks_hr_all on public.tasks;" "drop_policy_tasks_hr_all"
Run-Sql "drop policy if exists tasks_self_read on public.tasks;" "drop_policy_tasks_self_read"
Run-Sql "drop policy if exists tasks_self_update on public.tasks;" "drop_policy_tasks_self_update"
Run-Sql "create policy tasks_hr_all on public.tasks for all to authenticated using (coalesce(auth.jwt()->'app_metadata'->>'role', auth.jwt()->'user_metadata'->>'role', '') = 'hr') with check (coalesce(auth.jwt()->'app_metadata'->>'role', auth.jwt()->'user_metadata'->>'role', '') = 'hr');" "policy_tasks_hr_all"
Run-Sql "create policy tasks_self_read on public.tasks for select to authenticated using (exists (select 1 from public.employees e where e.id = tasks.assigned_to and e.user_id = auth.uid()));" "policy_tasks_self_read"
Run-Sql "create policy tasks_self_update on public.tasks for update to authenticated using (exists (select 1 from public.employees e where e.id = tasks.assigned_to and e.user_id = auth.uid())) with check (exists (select 1 from public.employees e where e.id = tasks.assigned_to and e.user_id = auth.uid()));" "policy_tasks_self_update"

Run-Sql "drop policy if exists task_submissions_hr_all on public.task_submissions;" "drop_policy_task_submissions_hr_all"
Run-Sql "drop policy if exists task_submissions_self_rw on public.task_submissions;" "drop_policy_task_submissions_self_rw"
Run-Sql "create policy task_submissions_hr_all on public.task_submissions for all to authenticated using (coalesce(auth.jwt()->'app_metadata'->>'role', auth.jwt()->'user_metadata'->>'role', '') = 'hr') with check (coalesce(auth.jwt()->'app_metadata'->>'role', auth.jwt()->'user_metadata'->>'role', '') = 'hr');" "policy_task_submissions_hr_all"
Run-Sql "create policy task_submissions_self_rw on public.task_submissions for all to authenticated using (exists (select 1 from public.employees e where e.id = task_submissions.employee_id and e.user_id = auth.uid())) with check (exists (select 1 from public.employees e where e.id = task_submissions.employee_id and e.user_id = auth.uid()));" "policy_task_submissions_self_rw"

Run-Sql "drop policy if exists calendar_events_hr_all on public.calendar_events;" "drop_policy_calendar_events_hr_all"
Run-Sql "drop policy if exists calendar_events_self_rw on public.calendar_events;" "drop_policy_calendar_events_self_rw"
Run-Sql "create policy calendar_events_hr_all on public.calendar_events for all to authenticated using (coalesce(auth.jwt()->'app_metadata'->>'role', auth.jwt()->'user_metadata'->>'role', '') = 'hr') with check (coalesce(auth.jwt()->'app_metadata'->>'role', auth.jwt()->'user_metadata'->>'role', '') = 'hr');" "policy_calendar_events_hr_all"
Run-Sql "create policy calendar_events_self_rw on public.calendar_events for all to authenticated using (exists (select 1 from public.employees e where e.id = calendar_events.employee_id and e.user_id = auth.uid())) with check (exists (select 1 from public.employees e where e.id = calendar_events.employee_id and e.user_id = auth.uid()));" "policy_calendar_events_self_rw"

Run-Sql "drop policy if exists chat_messages_hr_all on public.chat_messages;" "drop_policy_chat_messages_hr_all"
Run-Sql "drop policy if exists chat_messages_self_rw on public.chat_messages;" "drop_policy_chat_messages_self_rw"
Run-Sql "create policy chat_messages_hr_all on public.chat_messages for all to authenticated using (coalesce(auth.jwt()->'app_metadata'->>'role', auth.jwt()->'user_metadata'->>'role', '') = 'hr') with check (coalesce(auth.jwt()->'app_metadata'->>'role', auth.jwt()->'user_metadata'->>'role', '') = 'hr');" "policy_chat_messages_hr_all"
Run-Sql "create policy chat_messages_self_rw on public.chat_messages for all to authenticated using (exists (select 1 from public.employees e where e.id = chat_messages.sender_id and e.user_id = auth.uid())) with check (exists (select 1 from public.employees e where e.id = chat_messages.sender_id and e.user_id = auth.uid()));" "policy_chat_messages_self_rw"

Run-Sql "drop policy if exists notifications_hr_all on public.notifications;" "drop_policy_notifications_hr_all"
Run-Sql "drop policy if exists notifications_self_rw on public.notifications;" "drop_policy_notifications_self_rw"
Run-Sql "create policy notifications_hr_all on public.notifications for all to authenticated using (coalesce(auth.jwt()->'app_metadata'->>'role', auth.jwt()->'user_metadata'->>'role', '') = 'hr') with check (coalesce(auth.jwt()->'app_metadata'->>'role', auth.jwt()->'user_metadata'->>'role', '') = 'hr');" "policy_notifications_hr_all"
Run-Sql "create policy notifications_self_rw on public.notifications for all to authenticated using (exists (select 1 from public.employees e where e.id = notifications.employee_id and e.user_id = auth.uid())) with check (exists (select 1 from public.employees e where e.id = notifications.employee_id and e.user_id = auth.uid()));" "policy_notifications_self_rw"

Write-Host 'Schema setup complete.'
