-- UniGuard v2.1 upgrade for an EXISTING installation.
-- Run once in Supabase SQL Editor AFTER the original schema.sql has been applied.
-- Idempotent: safe to re-run. Does not drop tables, reset accounts, or reseed records.

-- Recoverable soft-archive fields for student records.
alter table public.students
  add column if not exists archived_at timestamptz,
  add column if not exists archived_by uuid references auth.users(id),
  add column if not exists archive_reason text;

create index if not exists students_active_created_idx
  on public.students(created_at desc) where archived_at is null;
create index if not exists students_archived_at_idx
  on public.students(archived_at desc) where archived_at is not null;
create index if not exists registrations_academic_period_idx
  on public.registrations(academic_year, semester);
create index if not exists audit_logs_created_at_idx
  on public.audit_logs(created_at desc);

-- Make audit records less likely to expose encrypted contact-field payloads.
-- Note: the current phone_encrypted column is only a placeholder; do not put
-- plaintext phone numbers into it. Actual encryption requires server-side key handling.
create or replace function public.audit_academic_change() returns trigger
language plpgsql security definer set search_path = public as $$
declare rec jsonb; entity text;
begin
  rec := (case when tg_op = 'DELETE' then to_jsonb(old) else to_jsonb(new) end) - 'phone_encrypted';
  entity := coalesce(rec->>'id', rec->>'student_number', rec->>'staff_number', rec->>'course_code', 'unknown');
  insert into public.audit_logs(actor_id, action, entity_type, entity_id, details)
  values(auth.uid(), tg_op, tg_table_name, entity, jsonb_build_object('record', rec));
  if tg_op = 'DELETE' then return old; else return new; end if;
end; $$;

-- Allow Super Admin restore-event records. The protected restore RPC below
-- performs a department-only configuration restore, not academic-record changes.
drop policy if exists "admins record restore events" on public.restore_events;
create policy "admins record restore events" on public.restore_events
  for insert to authenticated
  with check (public.has_any_role(array['super_admin']::public.app_role[]));

-- Helpful indexes for profile lookups and course registrations.
create index if not exists profiles_role_active_idx on public.profiles(role, is_active);
create index if not exists students_department_idx on public.students(department_id);
create index if not exists staff_department_idx on public.staff(department_id);
create index if not exists courses_department_idx on public.courses(department_id);

comment on column public.students.archived_at is 'Non-null means the student is archived; the row remains recoverable.';
comment on column public.students.archived_by is 'Auth user who archived the student record.';
comment on column public.students.archive_reason is 'Administrative reason for archiving; do not store sensitive personal data.';

-- Prevent accidental lockout by refusing to demote/deactivate the final
-- active Super Admin account.
create or replace function public.prevent_last_super_admin_lockout()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if old.role = 'super_admin'::public.app_role
     and old.is_active = true
     and (new.role <> 'super_admin'::public.app_role or new.is_active = false)
     and not exists (
       select 1 from public.profiles p
       where p.id <> old.id
         and p.role = 'super_admin'::public.app_role
         and p.is_active = true
     ) then
    raise exception 'Cannot deactivate or demote the last active Super Admin.';
  end if;
  return new;
end;
$$;

drop trigger if exists profiles_prevent_last_super_admin_lockout on public.profiles;
create trigger profiles_prevent_last_super_admin_lockout
before update of role, is_active on public.profiles
for each row execute function public.prevent_last_super_admin_lockout();

-- Safe restore: restore department definitions only. Existing auth identities,
-- account roles, student/staff/course/registration rows are never rewritten.
create or replace function public.restore_configuration_snapshot(p_snapshot_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  snap public.configuration_snapshots%rowtype;
  item jsonb;
  restored_count integer := 0;
  summary jsonb;
begin
  if auth.uid() is null
     or coalesce(auth.jwt() ->> 'aal', '') <> 'aal2'
     or public.current_app_role() <> 'super_admin'::public.app_role then
    raise exception 'A verified Super Admin session (AAL2) is required.' using errcode = '42501';
  end if;

  select * into snap
  from public.configuration_snapshots
  where id = p_snapshot_id;

  if not found then
    raise exception 'Configuration snapshot not found.' using errcode = 'P0002';
  end if;

  if jsonb_typeof(snap.configuration -> 'departments') is distinct from 'array' then
    raise exception 'Snapshot does not contain a valid departments array.' using errcode = '22023';
  end if;

  for item in select value from jsonb_array_elements(snap.configuration -> 'departments')
  loop
    if nullif(trim(item ->> 'name'), '') is null
       or nullif(trim(item ->> 'code'), '') is null then
      raise exception 'Snapshot contains a department without a name or code.' using errcode = '22023';
    end if;
    insert into public.departments(name, code)
    values(trim(item ->> 'name'), upper(trim(item ->> 'code')))
    on conflict (code) do update set name = excluded.name;
    restored_count := restored_count + 1;
  end loop;

  summary := jsonb_build_object(
    'restored_sections', jsonb_build_array('departments'),
    'department_rows_processed', restored_count,
    'excluded_sections', jsonb_build_array('profile_roles', 'auth_identities', 'students', 'staff', 'courses', 'registrations')
  );

  insert into public.restore_events(snapshot_id, restored_by, change_summary)
  values(snap.id, auth.uid(), summary);

  return summary;
end;
$$;

revoke all on function public.restore_configuration_snapshot(uuid) from public;
grant execute on function public.restore_configuration_snapshot(uuid) to authenticated;

comment on function public.restore_configuration_snapshot(uuid) is
  'AAL2 Super Admin only. Restores department names/codes only; never changes roles, auth identities, or academic records.';


-- Include security-sensitive role and activation changes in the audit trail.
drop trigger if exists profiles_role_audit on public.profiles;
create trigger profiles_role_audit
after update of role, is_active on public.profiles
for each row execute function public.audit_academic_change();
