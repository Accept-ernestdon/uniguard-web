-- UniGuard initial PostgreSQL schema for Supabase.
-- Apply in Supabase SQL Editor. RLS is enabled on all academic tables.
create extension if not exists pgcrypto;

create type public.app_role as enum ('super_admin','academic_officer','lecturer','student');
create type public.record_status as enum ('active','pending','inactive');

create table public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  full_name text not null,
  email text not null unique,
  role public.app_role not null default 'student',
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create table public.departments (
  id uuid primary key default gen_random_uuid(),
  name text not null unique,
  code text not null unique,
  created_at timestamptz not null default now()
);
create table public.students (
  id uuid primary key default gen_random_uuid(),
  student_number text not null unique,
  full_name text not null,
  email text not null unique,
  department_id uuid references public.departments(id),
  level text not null,
  status public.record_status not null default 'active',
  phone_encrypted text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create table public.staff (
  id uuid primary key default gen_random_uuid(),
  staff_number text not null unique,
  full_name text not null,
  email text not null unique,
  department_id uuid references public.departments(id),
  title text,
  status public.record_status not null default 'active',
  created_at timestamptz not null default now()
);
create table public.courses (
  id uuid primary key default gen_random_uuid(),
  course_code text not null unique,
  course_name text not null,
  department_id uuid references public.departments(id),
  lecturer_id uuid references public.staff(id),
  credit_hours integer not null default 3 check (credit_hours between 1 and 12),
  created_at timestamptz not null default now()
);
create table public.registrations (
  id uuid primary key default gen_random_uuid(),
  student_id uuid not null references public.students(id),
  course_id uuid not null references public.courses(id),
  academic_year text not null,
  semester text not null,
  registered_at timestamptz not null default now(),
  unique(student_id,course_id,academic_year,semester)
);
create table public.audit_logs (
  id bigint generated always as identity primary key,
  actor_id uuid references auth.users(id),
  action text not null,
  entity_type text not null,
  entity_id text,
  details jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);
create table public.archived_users (
  id uuid primary key default gen_random_uuid(),
  original_user_id uuid,
  email text not null,
  full_name text not null,
  former_role public.app_role,
  archived_by uuid references auth.users(id),
  archived_at timestamptz not null default now(),
  reason text
);
-- Configuration snapshots intentionally contain ONLY approved settings/role mappings.
-- They do not contain student, staff, course, registration or auth-user records.
create table public.configuration_snapshots (
  id uuid primary key default gen_random_uuid(),
  label text not null,
  configuration jsonb not null,
  created_by uuid references auth.users(id),
  created_at timestamptz not null default now()
);
create table public.restore_events (
  id uuid primary key default gen_random_uuid(),
  snapshot_id uuid references public.configuration_snapshots(id),
  restored_by uuid references auth.users(id),
  restored_at timestamptz not null default now(),
  change_summary jsonb not null default '{}'::jsonb
);

create or replace function public.current_app_role()
returns public.app_role language sql stable security definer set search_path=public
as $$ select role from public.profiles where id=auth.uid() and is_active=true $$;
create or replace function public.has_any_role(allowed public.app_role[])
returns boolean language sql stable security definer set search_path=public
as $$ select coalesce(public.current_app_role() = any(allowed),false) and coalesce(auth.jwt() ->> 'aal' = 'aal2', false) $$;

-- Require a verified second factor (AAL2) for all role-gated operations.
-- UniGuard's application also blocks workspace access until TOTP verification succeeds.
create or replace function public.set_updated_at() returns trigger language plpgsql as $$
begin new.updated_at = now(); return new; end; $$;
create trigger profiles_set_updated_at before update on public.profiles for each row execute function public.set_updated_at();
create trigger students_set_updated_at before update on public.students for each row execute function public.set_updated_at();

-- Record academic data changes automatically. The function is SECURITY DEFINER so
-- ordinary academic users do not need direct INSERT permission on audit_logs.
create or replace function public.audit_academic_change() returns trigger
language plpgsql security definer set search_path = public as $$
declare rec jsonb; entity text;
begin
  rec := case when tg_op = 'DELETE' then to_jsonb(old) else to_jsonb(new) end;
  entity := coalesce(rec->>'id', rec->>'student_number', rec->>'staff_number', rec->>'course_code', 'unknown');
  insert into public.audit_logs(actor_id, action, entity_type, entity_id, details)
  values(auth.uid(), tg_op, tg_table_name, entity, jsonb_build_object('record', rec));
  if tg_op = 'DELETE' then return old; else return new; end if;
end; $$;
create trigger students_audit after insert or update or delete on public.students for each row execute function public.audit_academic_change();
create trigger staff_audit after insert or update or delete on public.staff for each row execute function public.audit_academic_change();
create trigger courses_audit after insert or update or delete on public.courses for each row execute function public.audit_academic_change();
create trigger registrations_audit after insert or update or delete on public.registrations for each row execute function public.audit_academic_change();

alter table public.profiles enable row level security;
alter table public.departments enable row level security;
alter table public.students enable row level security;
alter table public.staff enable row level security;
alter table public.courses enable row level security;
alter table public.registrations enable row level security;
alter table public.audit_logs enable row level security;
alter table public.archived_users enable row level security;
alter table public.configuration_snapshots enable row level security;
alter table public.restore_events enable row level security;

create policy "profiles self or admins read" on public.profiles for select to authenticated using (id=auth.uid() or public.has_any_role(array['super_admin','academic_officer']::public.app_role[]));
create policy "admins manage profiles" on public.profiles for all to authenticated using (public.has_any_role(array['super_admin']::public.app_role[])) with check (public.has_any_role(array['super_admin']::public.app_role[]));
create policy "authenticated read departments" on public.departments for select to authenticated using (true);
create policy "admins manage departments" on public.departments for all to authenticated using (public.has_any_role(array['super_admin','academic_officer']::public.app_role[])) with check (public.has_any_role(array['super_admin','academic_officer']::public.app_role[]));
create policy "academic team read students" on public.students for select to authenticated using (public.has_any_role(array['super_admin','academic_officer','lecturer']::public.app_role[]));
create policy "admins manage students" on public.students for all to authenticated using (public.has_any_role(array['super_admin','academic_officer']::public.app_role[])) with check (public.has_any_role(array['super_admin','academic_officer']::public.app_role[]));
create policy "staff read authenticated" on public.staff for select to authenticated using (true);
create policy "admins manage staff" on public.staff for all to authenticated using (public.has_any_role(array['super_admin','academic_officer']::public.app_role[])) with check (public.has_any_role(array['super_admin','academic_officer']::public.app_role[]));
create policy "courses read authenticated" on public.courses for select to authenticated using (true);
create policy "admins manage courses" on public.courses for all to authenticated using (public.has_any_role(array['super_admin','academic_officer']::public.app_role[])) with check (public.has_any_role(array['super_admin','academic_officer']::public.app_role[]));
create policy "registrations read academic roles" on public.registrations for select to authenticated using (public.has_any_role(array['super_admin','academic_officer','lecturer']::public.app_role[]));
create policy "admins manage registrations" on public.registrations for all to authenticated using (public.has_any_role(array['super_admin','academic_officer']::public.app_role[])) with check (public.has_any_role(array['super_admin','academic_officer']::public.app_role[]));
create policy "admins read audit" on public.audit_logs for select to authenticated using (public.has_any_role(array['super_admin']::public.app_role[]));
create policy "admins read archive" on public.archived_users for select to authenticated using (public.has_any_role(array['super_admin']::public.app_role[]));
create policy "admins manage snapshots" on public.configuration_snapshots for all to authenticated using (public.has_any_role(array['super_admin']::public.app_role[])) with check (public.has_any_role(array['super_admin']::public.app_role[]));
create policy "admins read restore events" on public.restore_events for select to authenticated using (public.has_any_role(array['super_admin']::public.app_role[]));

insert into public.departments(name,code) values
('Industrial Software Engineering','ISE'),('Computer Science','CSC'),('Information Technology','IT'),('Nursing','NUR'),('Business Administration','BUS'),('Accounting','ACC')
on conflict do nothing;

-- Synthetic demo data: creates 50 students and 50 course registrations.
-- Safe to run once after applying the schema; generated identities are fictional.
insert into public.courses(course_code,course_name,department_id,credit_hours)
select v.code,v.name,d.id,3 from (values
 ('ISE301','Software Engineering','ISE'),('ISE305','Database Management Systems','ISE'),('CSC302','Data Communications','CSC'),('IT201','Web Technologies','IT'),('BUS201','Business Communication','BUS')
) as v(code,name,dept) join public.departments d on d.code=v.dept
on conflict(course_code) do nothing;

insert into public.students(student_number,full_name,email,department_id,level,status)
select 'PU-DEMO-'||lpad(g::text,3,'0'),
       (array['Ama','Kwame','Abigail','Daniel','Esi','Michael','Priscilla','Samuel','Josephine','David'])[((g-1)%10)+1]||' '||
       (array['Mensah','Owusu','Arthur','Boateng','Nyarko','Agyeman','Addo','Tetteh','Ofori','Asare'])[((g-1)%10)+1],
       'student'||g||'@demo.pentvars.edu.gh',
       (select id from public.departments order by code offset ((g-1)%6) limit 1),
       'Level '||((g-1)%4+1)*100,
       case when g%13=0 then 'pending'::public.record_status else 'active'::public.record_status end
from generate_series(1,50) as g
on conflict(student_number) do nothing;

insert into public.registrations(student_id,course_id,academic_year,semester)
select s.id,c.id,'2026/2027','First'
from (select id,row_number() over(order by student_number) rn from public.students where student_number like 'PU-DEMO-%') s
join (select id,row_number() over(order by course_code) rn from public.courses where course_code in ('ISE301','ISE305','CSC302','IT201','BUS201')) c
on (s.rn-1)%5+1=c.rn
where s.rn<=50
on conflict(student_id,course_id,academic_year,semester) do nothing;
