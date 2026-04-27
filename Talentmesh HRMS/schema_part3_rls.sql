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

drop policy if exists employees_hr_all on public.employees;
drop policy if exists employees_self_select on public.employees;
drop policy if exists employees_self_update on public.employees;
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

drop policy if exists attendance_hr_all on public.attendance;
drop policy if exists attendance_self_read on public.attendance;
drop policy if exists attendance_self_write on public.attendance;
drop policy if exists attendance_self_update on public.attendance;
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

drop policy if exists leaves_hr_all on public.leaves;
drop policy if exists leaves_self_read on public.leaves;
drop policy if exists leaves_self_insert on public.leaves;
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

drop policy if exists holidays_all_read on public.holidays;
drop policy if exists holidays_hr_write on public.holidays;
create policy holidays_all_read on public.holidays
for select to authenticated
using (true);
create policy holidays_hr_write on public.holidays
for all to authenticated
using (public.is_hr_user())
with check (public.is_hr_user());

drop policy if exists policies_hr_all on public.hr_policies;
drop policy if exists policies_visible_to_all on public.hr_policies;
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

drop policy if exists tasks_hr_all on public.tasks;
drop policy if exists tasks_self_read on public.tasks;
drop policy if exists tasks_self_update on public.tasks;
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

drop policy if exists task_submissions_hr_all on public.task_submissions;
drop policy if exists task_submissions_self_rw on public.task_submissions;
create policy task_submissions_hr_all on public.task_submissions
for all to authenticated
using (public.is_hr_user())
with check (public.is_hr_user());
create policy task_submissions_self_rw on public.task_submissions
for all to authenticated
using (employee_id = public.current_employee_id())
with check (employee_id = public.current_employee_id());

drop policy if exists calendar_events_hr_all on public.calendar_events;
drop policy if exists calendar_events_self_rw on public.calendar_events;
create policy calendar_events_hr_all on public.calendar_events
for all to authenticated
using (public.is_hr_user())
with check (public.is_hr_user());
create policy calendar_events_self_rw on public.calendar_events
for all to authenticated
using (employee_id = public.current_employee_id())
with check (employee_id = public.current_employee_id());

drop policy if exists chat_messages_hr_all on public.chat_messages;
drop policy if exists chat_messages_self_rw on public.chat_messages;
create policy chat_messages_hr_all on public.chat_messages
for all to authenticated
using (public.is_hr_user())
with check (public.is_hr_user());
create policy chat_messages_self_rw on public.chat_messages
for all to authenticated
using (sender_id = public.current_employee_id())
with check (sender_id = public.current_employee_id());

drop policy if exists notifications_hr_all on public.notifications;
drop policy if exists notifications_self_rw on public.notifications;
create policy notifications_hr_all on public.notifications
for all to authenticated
using (public.is_hr_user())
with check (public.is_hr_user());
create policy notifications_self_rw on public.notifications
for all to authenticated
using (employee_id = public.current_employee_id())
with check (employee_id = public.current_employee_id());
