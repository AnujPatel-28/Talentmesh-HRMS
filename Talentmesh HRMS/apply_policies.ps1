$ErrorActionPreference = 'Stop'

function Run-Sql {
  param([string]$Sql, [string]$Label)
  Write-Host "Running: $Label"
  npx insforge db query $Sql | Out-Host
  if ($LASTEXITCODE -ne 0) {
    throw "Failed: $Label"
  }
}

$hr = "exists (select 1 from auth.users u where u.id = auth.uid() and coalesce(u.metadata->>'role', u.metadata->>'role', '') = 'hr')"

Run-Sql "drop policy if exists employees_hr_all on public.employees;" "drop_policy_employees_hr_all"
Run-Sql "drop policy if exists employees_self_select on public.employees;" "drop_policy_employees_self_select"
Run-Sql "drop policy if exists employees_self_update on public.employees;" "drop_policy_employees_self_update"
Run-Sql "create policy employees_hr_all on public.employees for all to authenticated using ($hr) with check ($hr);" "policy_employees_hr_all"
Run-Sql "create policy employees_self_select on public.employees for select to authenticated using (user_id = auth.uid());" "policy_employees_self_select"
Run-Sql "create policy employees_self_update on public.employees for update to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());" "policy_employees_self_update"

Run-Sql "drop policy if exists attendance_hr_all on public.attendance;" "drop_policy_attendance_hr_all"
Run-Sql "drop policy if exists attendance_self_read on public.attendance;" "drop_policy_attendance_self_read"
Run-Sql "drop policy if exists attendance_self_write on public.attendance;" "drop_policy_attendance_self_write"
Run-Sql "drop policy if exists attendance_self_update on public.attendance;" "drop_policy_attendance_self_update"
Run-Sql "create policy attendance_hr_all on public.attendance for all to authenticated using ($hr) with check ($hr);" "policy_attendance_hr_all"
Run-Sql "create policy attendance_self_read on public.attendance for select to authenticated using (exists (select 1 from public.employees e where e.id = attendance.employee_id and e.user_id = auth.uid()));" "policy_attendance_self_read"
Run-Sql "create policy attendance_self_write on public.attendance for insert to authenticated with check (exists (select 1 from public.employees e where e.id = attendance.employee_id and e.user_id = auth.uid()));" "policy_attendance_self_write"
Run-Sql "create policy attendance_self_update on public.attendance for update to authenticated using (exists (select 1 from public.employees e where e.id = attendance.employee_id and e.user_id = auth.uid())) with check (exists (select 1 from public.employees e where e.id = attendance.employee_id and e.user_id = auth.uid()));" "policy_attendance_self_update"

Run-Sql "drop policy if exists leaves_hr_all on public.leaves;" "drop_policy_leaves_hr_all"
Run-Sql "drop policy if exists leaves_self_read on public.leaves;" "drop_policy_leaves_self_read"
Run-Sql "drop policy if exists leaves_self_insert on public.leaves;" "drop_policy_leaves_self_insert"
Run-Sql "create policy leaves_hr_all on public.leaves for all to authenticated using ($hr) with check ($hr);" "policy_leaves_hr_all"
Run-Sql "create policy leaves_self_read on public.leaves for select to authenticated using (exists (select 1 from public.employees e where e.id = leaves.employee_id and e.user_id = auth.uid()));" "policy_leaves_self_read"
Run-Sql "create policy leaves_self_insert on public.leaves for insert to authenticated with check (exists (select 1 from public.employees e where e.id = leaves.employee_id and e.user_id = auth.uid()));" "policy_leaves_self_insert"

Run-Sql "drop policy if exists holidays_all_read on public.holidays;" "drop_policy_holidays_all_read"
Run-Sql "drop policy if exists holidays_hr_write on public.holidays;" "drop_policy_holidays_hr_write"
Run-Sql "create policy holidays_all_read on public.holidays for select to authenticated using (true);" "policy_holidays_all_read"
Run-Sql "create policy holidays_hr_write on public.holidays for all to authenticated using ($hr) with check ($hr);" "policy_holidays_hr_write"

Run-Sql "drop policy if exists policies_hr_all on public.hr_policies;" "drop_policy_policies_hr_all"
Run-Sql "drop policy if exists policies_visible_to_all on public.hr_policies;" "drop_policy_policies_visible_to_all"
Run-Sql "create policy policies_hr_all on public.hr_policies for all to authenticated using ($hr) with check ($hr);" "policy_policies_hr_all"
Run-Sql "create policy policies_visible_to_all on public.hr_policies for select to authenticated using (visible_to = 'all' or (visible_to = 'department-specific' and department_filter is not null and exists (select 1 from public.employees e where e.user_id = auth.uid() and e.department = hr_policies.department_filter)));" "policy_policies_visible_to_all"

Run-Sql "drop policy if exists tasks_hr_all on public.tasks;" "drop_policy_tasks_hr_all"
Run-Sql "drop policy if exists tasks_self_read on public.tasks;" "drop_policy_tasks_self_read"
Run-Sql "drop policy if exists tasks_self_update on public.tasks;" "drop_policy_tasks_self_update"
Run-Sql "create policy tasks_hr_all on public.tasks for all to authenticated using ($hr) with check ($hr);" "policy_tasks_hr_all"
Run-Sql "create policy tasks_self_read on public.tasks for select to authenticated using (exists (select 1 from public.employees e where e.id = tasks.assigned_to and e.user_id = auth.uid()));" "policy_tasks_self_read"
Run-Sql "create policy tasks_self_update on public.tasks for update to authenticated using (exists (select 1 from public.employees e where e.id = tasks.assigned_to and e.user_id = auth.uid())) with check (exists (select 1 from public.employees e where e.id = tasks.assigned_to and e.user_id = auth.uid()));" "policy_tasks_self_update"

Run-Sql "drop policy if exists task_submissions_hr_all on public.task_submissions;" "drop_policy_task_submissions_hr_all"
Run-Sql "drop policy if exists task_submissions_self_rw on public.task_submissions;" "drop_policy_task_submissions_self_rw"
Run-Sql "create policy task_submissions_hr_all on public.task_submissions for all to authenticated using ($hr) with check ($hr);" "policy_task_submissions_hr_all"
Run-Sql "create policy task_submissions_self_rw on public.task_submissions for all to authenticated using (exists (select 1 from public.employees e where e.id = task_submissions.employee_id and e.user_id = auth.uid())) with check (exists (select 1 from public.employees e where e.id = task_submissions.employee_id and e.user_id = auth.uid()));" "policy_task_submissions_self_rw"

Run-Sql "drop policy if exists calendar_events_hr_all on public.calendar_events;" "drop_policy_calendar_events_hr_all"
Run-Sql "drop policy if exists calendar_events_self_rw on public.calendar_events;" "drop_policy_calendar_events_self_rw"
Run-Sql "create policy calendar_events_hr_all on public.calendar_events for all to authenticated using ($hr) with check ($hr);" "policy_calendar_events_hr_all"
Run-Sql "create policy calendar_events_self_rw on public.calendar_events for all to authenticated using (exists (select 1 from public.employees e where e.id = calendar_events.employee_id and e.user_id = auth.uid())) with check (exists (select 1 from public.employees e where e.id = calendar_events.employee_id and e.user_id = auth.uid()));" "policy_calendar_events_self_rw"

Run-Sql "drop policy if exists chat_messages_hr_all on public.chat_messages;" "drop_policy_chat_messages_hr_all"
Run-Sql "drop policy if exists chat_messages_self_rw on public.chat_messages;" "drop_policy_chat_messages_self_rw"
Run-Sql "create policy chat_messages_hr_all on public.chat_messages for all to authenticated using ($hr) with check ($hr);" "policy_chat_messages_hr_all"
Run-Sql "create policy chat_messages_self_rw on public.chat_messages for all to authenticated using (exists (select 1 from public.employees e where e.id = chat_messages.sender_id and e.user_id = auth.uid())) with check (exists (select 1 from public.employees e where e.id = chat_messages.sender_id and e.user_id = auth.uid()));" "policy_chat_messages_self_rw"

Run-Sql "drop policy if exists notifications_hr_all on public.notifications;" "drop_policy_notifications_hr_all"
Run-Sql "drop policy if exists notifications_self_rw on public.notifications;" "drop_policy_notifications_self_rw"
Run-Sql "create policy notifications_hr_all on public.notifications for all to authenticated using ($hr) with check ($hr);" "policy_notifications_hr_all"
Run-Sql "create policy notifications_self_rw on public.notifications for all to authenticated using (exists (select 1 from public.employees e where e.id = notifications.employee_id and e.user_id = auth.uid())) with check (exists (select 1 from public.employees e where e.id = notifications.employee_id and e.user_id = auth.uid()));" "policy_notifications_self_rw"

Write-Host 'Policies setup complete.'

