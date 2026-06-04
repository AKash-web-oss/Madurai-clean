-- Shared Supabase schema for:
-- 1) D:\madurai_ops (admin + worker app)
-- 2) D:\madu_clean (civilian + vendor app)
--
-- Run this in Supabase SQL Editor (project owner/service role context).

create extension if not exists pgcrypto;

-- ============================================================================
-- TABLE: profiles
-- Purpose: Master user profile mapped 1:1 to auth.users with app role/status.
-- ============================================================================
create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  full_name text not null default '',
  email text not null unique,
  phone text,
  role text not null check (role in ('admin', 'worker', 'civilian', 'vendor')),
  status text not null default 'pending' check (status in ('active', 'pending', 'suspended', 'rejected')),
  created_by uuid null references public.profiles(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- ============================================================================
-- TABLE: admin_profiles
-- Purpose: Admin-specific fields.
-- ============================================================================
create table if not exists public.admin_profiles (
  profile_id uuid primary key references public.profiles(id) on delete cascade,
  department text not null default '',
  zone text not null default '',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- ============================================================================
-- TABLE: worker_profiles
-- Purpose: Worker-specific fields and linkage to admin creator/owner.
-- ============================================================================
create table if not exists public.worker_profiles (
  profile_id uuid primary key references public.profiles(id) on delete cascade,
  admin_id uuid not null references public.profiles(id),
  department text not null default '',
  zone text not null default '',
  worker_code text not null unique,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- ============================================================================
-- TABLE: civilian_profiles
-- Purpose: Civilian-specific fields.
-- ============================================================================
create table if not exists public.civilian_profiles (
  profile_id uuid primary key references public.profiles(id) on delete cascade,
  address text not null default '',
  ward text not null default '',
  city text not null default 'Madurai',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- ============================================================================
-- TABLE: vendor_profiles
-- Purpose: Vendor business profile + admin verification state.
-- ============================================================================
create table if not exists public.vendor_profiles (
  profile_id uuid primary key references public.profiles(id) on delete cascade,
  business_name text not null default '',
  business_type text not null default '',
  address text not null default '',
  ward text not null default '',
  verification_status text not null default 'pending'
    check (verification_status in ('pending', 'verified', 'rejected', 'suspended')),
  verified_by uuid null references public.profiles(id),
  verified_at timestamptz null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- ============================================================================
-- TABLE: complaints
-- Purpose: Complaint records created in madu_clean and managed in madurai_ops.
-- ============================================================================
create table if not exists public.complaints (
  id uuid primary key default gen_random_uuid(),
  civilian_id uuid not null references public.profiles(id),
  assigned_worker_id uuid null references public.profiles(id),
  assigned_vendor_id uuid null references public.profiles(id),
  category text not null default 'other',
  title text not null default '',
  description text not null default '',
  address text not null default '',
  ward text not null default '',
  latitude numeric null,
  longitude numeric null,
  photo_url text null,
  status text not null default 'submitted'
    check (status in ('submitted', 'reviewed', 'assigned', 'in_progress', 'resolved', 'rejected')),
  priority text not null default 'medium'
    check (priority in ('low', 'medium', 'high', 'urgent')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- ============================================================================
-- TABLE: complaint_updates
-- Purpose: Immutable status-change audit trail for complaints.
-- ============================================================================
create table if not exists public.complaint_updates (
  id uuid primary key default gen_random_uuid(),
  complaint_id uuid not null references public.complaints(id) on delete cascade,
  updated_by uuid not null references public.profiles(id),
  old_status text not null,
  new_status text not null,
  note text not null default '',
  created_at timestamptz not null default now()
);

-- ============================================================================
-- INDEXES
-- ============================================================================
create index if not exists idx_profiles_role on public.profiles(role);
create index if not exists idx_profiles_status on public.profiles(status);
create index if not exists idx_profiles_created_by on public.profiles(created_by);

create index if not exists idx_worker_profiles_admin_id on public.worker_profiles(admin_id);
create index if not exists idx_worker_profiles_zone on public.worker_profiles(zone);

create index if not exists idx_vendor_profiles_verification_status on public.vendor_profiles(verification_status);
create index if not exists idx_vendor_profiles_verified_by on public.vendor_profiles(verified_by);

create index if not exists idx_complaints_civilian_id on public.complaints(civilian_id);
create index if not exists idx_complaints_assigned_worker_id on public.complaints(assigned_worker_id);
create index if not exists idx_complaints_assigned_vendor_id on public.complaints(assigned_vendor_id);
create index if not exists idx_complaints_status on public.complaints(status);
create index if not exists idx_complaints_priority on public.complaints(priority);
create index if not exists idx_complaints_created_at on public.complaints(created_at desc);
create index if not exists idx_complaints_ward on public.complaints(ward);

create index if not exists idx_complaint_updates_complaint_id on public.complaint_updates(complaint_id);
create index if not exists idx_complaint_updates_updated_by on public.complaint_updates(updated_by);
create index if not exists idx_complaint_updates_created_at on public.complaint_updates(created_at desc);

-- ============================================================================
-- TRIGGERS: updated_at automation
-- ============================================================================
create or replace function public.set_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

drop trigger if exists trg_profiles_updated_at on public.profiles;
create trigger trg_profiles_updated_at
before update on public.profiles
for each row execute function public.set_updated_at();

drop trigger if exists trg_admin_profiles_updated_at on public.admin_profiles;
create trigger trg_admin_profiles_updated_at
before update on public.admin_profiles
for each row execute function public.set_updated_at();

drop trigger if exists trg_worker_profiles_updated_at on public.worker_profiles;
create trigger trg_worker_profiles_updated_at
before update on public.worker_profiles
for each row execute function public.set_updated_at();

drop trigger if exists trg_civilian_profiles_updated_at on public.civilian_profiles;
create trigger trg_civilian_profiles_updated_at
before update on public.civilian_profiles
for each row execute function public.set_updated_at();

drop trigger if exists trg_vendor_profiles_updated_at on public.vendor_profiles;
create trigger trg_vendor_profiles_updated_at
before update on public.vendor_profiles
for each row execute function public.set_updated_at();

drop trigger if exists trg_complaints_updated_at on public.complaints;
create trigger trg_complaints_updated_at
before update on public.complaints
for each row execute function public.set_updated_at();

-- ============================================================================
-- ROLE HELPER FUNCTIONS FOR RLS
-- ============================================================================
create or replace function public.current_user_role()
returns text
language sql
stable
security definer
set search_path = public
as $$
  select p.role
  from public.profiles p
  where p.id = auth.uid()
  limit 1;
$$;

create or replace function public.is_admin()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select public.current_user_role() = 'admin';
$$;

create or replace function public.is_worker()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select public.current_user_role() = 'worker';
$$;

create or replace function public.is_ops_user()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select public.current_user_role() in ('admin', 'worker');
$$;

grant execute on function public.current_user_role() to authenticated;
grant execute on function public.is_admin() to authenticated;
grant execute on function public.is_worker() to authenticated;
grant execute on function public.is_ops_user() to authenticated;

-- ============================================================================
-- ENABLE RLS
-- ============================================================================
alter table public.profiles enable row level security;
alter table public.admin_profiles enable row level security;
alter table public.worker_profiles enable row level security;
alter table public.civilian_profiles enable row level security;
alter table public.vendor_profiles enable row level security;
alter table public.complaints enable row level security;
alter table public.complaint_updates enable row level security;

-- ============================================================================
-- POLICIES: profiles
-- ============================================================================
drop policy if exists profiles_select_own on public.profiles;
create policy profiles_select_own
on public.profiles
for select
to authenticated
using ((select auth.uid()) = id);

drop policy if exists profiles_select_admin on public.profiles;
create policy profiles_select_admin
on public.profiles
for select
to authenticated
using (public.is_admin());

drop policy if exists profiles_insert_self_civilian_vendor on public.profiles;
create policy profiles_insert_self_civilian_vendor
on public.profiles
for insert
to authenticated
with check (
  (select auth.uid()) = id
  and role in ('civilian', 'vendor')
  and (
    (role = 'civilian' and status = 'active')
    or (role = 'vendor' and status = 'pending')
  )
);

drop policy if exists profiles_update_own on public.profiles;
create policy profiles_update_own
on public.profiles
for update
to authenticated
using ((select auth.uid()) = id)
with check ((select auth.uid()) = id);

drop policy if exists profiles_update_admin on public.profiles;
create policy profiles_update_admin
on public.profiles
for update
to authenticated
using (public.is_admin())
with check (public.is_admin());

-- ============================================================================
-- POLICIES: admin_profiles
-- ============================================================================
drop policy if exists admin_profiles_select_self on public.admin_profiles;
create policy admin_profiles_select_self
on public.admin_profiles
for select
to authenticated
using ((select auth.uid()) = profile_id);

drop policy if exists admin_profiles_select_admin on public.admin_profiles;
create policy admin_profiles_select_admin
on public.admin_profiles
for select
to authenticated
using (public.is_admin());

drop policy if exists admin_profiles_admin_write on public.admin_profiles;
create policy admin_profiles_admin_write
on public.admin_profiles
for all
to authenticated
using (public.is_admin())
with check (public.is_admin());

-- ============================================================================
-- POLICIES: worker_profiles
-- ============================================================================
drop policy if exists worker_profiles_select_self on public.worker_profiles;
create policy worker_profiles_select_self
on public.worker_profiles
for select
to authenticated
using ((select auth.uid()) = profile_id);

drop policy if exists worker_profiles_select_admin on public.worker_profiles;
create policy worker_profiles_select_admin
on public.worker_profiles
for select
to authenticated
using (public.is_admin());

drop policy if exists worker_profiles_admin_write on public.worker_profiles;
create policy worker_profiles_admin_write
on public.worker_profiles
for all
to authenticated
using (public.is_admin())
with check (public.is_admin());

-- ============================================================================
-- POLICIES: civilian_profiles
-- ============================================================================
drop policy if exists civilian_profiles_select_self on public.civilian_profiles;
create policy civilian_profiles_select_self
on public.civilian_profiles
for select
to authenticated
using ((select auth.uid()) = profile_id);

drop policy if exists civilian_profiles_select_admin on public.civilian_profiles;
create policy civilian_profiles_select_admin
on public.civilian_profiles
for select
to authenticated
using (public.is_admin());

drop policy if exists civilian_profiles_insert_self on public.civilian_profiles;
create policy civilian_profiles_insert_self
on public.civilian_profiles
for insert
to authenticated
with check ((select auth.uid()) = profile_id);

drop policy if exists civilian_profiles_update_self on public.civilian_profiles;
create policy civilian_profiles_update_self
on public.civilian_profiles
for update
to authenticated
using ((select auth.uid()) = profile_id)
with check ((select auth.uid()) = profile_id);

drop policy if exists civilian_profiles_admin_write on public.civilian_profiles;
create policy civilian_profiles_admin_write
on public.civilian_profiles
for all
to authenticated
using (public.is_admin())
with check (public.is_admin());

-- ============================================================================
-- POLICIES: vendor_profiles
-- ============================================================================
drop policy if exists vendor_profiles_select_self on public.vendor_profiles;
create policy vendor_profiles_select_self
on public.vendor_profiles
for select
to authenticated
using ((select auth.uid()) = profile_id);

drop policy if exists vendor_profiles_select_admin on public.vendor_profiles;
create policy vendor_profiles_select_admin
on public.vendor_profiles
for select
to authenticated
using (public.is_admin());

drop policy if exists vendor_profiles_insert_self on public.vendor_profiles;
create policy vendor_profiles_insert_self
on public.vendor_profiles
for insert
to authenticated
with check (
  (select auth.uid()) = profile_id
  and verification_status = 'pending'
  and verified_by is null
  and verified_at is null
);

drop policy if exists vendor_profiles_update_self_pending_only on public.vendor_profiles;
create policy vendor_profiles_update_self_pending_only
on public.vendor_profiles
for update
to authenticated
using ((select auth.uid()) = profile_id)
with check (
  (select auth.uid()) = profile_id
  and verification_status = 'pending'
  and verified_by is null
);

drop policy if exists vendor_profiles_admin_update on public.vendor_profiles;
create policy vendor_profiles_admin_update
on public.vendor_profiles
for update
to authenticated
using (public.is_admin())
with check (public.is_admin());

-- ============================================================================
-- POLICIES: complaints
-- ============================================================================
drop policy if exists complaints_select_admin on public.complaints;
create policy complaints_select_admin
on public.complaints
for select
to authenticated
using (public.is_admin());

drop policy if exists complaints_select_worker_assigned on public.complaints;
create policy complaints_select_worker_assigned
on public.complaints
for select
to authenticated
using (
  public.is_worker()
  and assigned_worker_id = (select auth.uid())
);

drop policy if exists complaints_select_civilian_own on public.complaints;
create policy complaints_select_civilian_own
on public.complaints
for select
to authenticated
using (civilian_id = (select auth.uid()));

drop policy if exists complaints_select_vendor_assigned_verified on public.complaints;
create policy complaints_select_vendor_assigned_verified
on public.complaints
for select
to authenticated
using (
  assigned_vendor_id = (select auth.uid())
  and exists (
    select 1
    from public.vendor_profiles vp
    where vp.profile_id = (select auth.uid())
      and vp.verification_status = 'verified'
  )
);

drop policy if exists complaints_insert_civilian on public.complaints;
create policy complaints_insert_civilian
on public.complaints
for insert
to authenticated
with check (
  civilian_id = (select auth.uid())
  and exists (
    select 1
    from public.profiles p
    where p.id = (select auth.uid())
      and p.role = 'civilian'
      and p.status = 'active'
  )
);

drop policy if exists complaints_update_admin on public.complaints;
create policy complaints_update_admin
on public.complaints
for update
to authenticated
using (public.is_admin())
with check (public.is_admin());

drop policy if exists complaints_update_worker_assigned on public.complaints;
create policy complaints_update_worker_assigned
on public.complaints
for update
to authenticated
using (
  public.is_worker()
  and assigned_worker_id = (select auth.uid())
)
with check (
  public.is_worker()
  and assigned_worker_id = (select auth.uid())
);

-- ============================================================================
-- POLICIES: complaint_updates
-- ============================================================================
drop policy if exists complaint_updates_select_admin on public.complaint_updates;
create policy complaint_updates_select_admin
on public.complaint_updates
for select
to authenticated
using (public.is_admin());

drop policy if exists complaint_updates_select_worker_assigned on public.complaint_updates;
create policy complaint_updates_select_worker_assigned
on public.complaint_updates
for select
to authenticated
using (
  public.is_worker()
  and exists (
    select 1
    from public.complaints c
    where c.id = complaint_updates.complaint_id
      and c.assigned_worker_id = (select auth.uid())
  )
);

drop policy if exists complaint_updates_select_civilian_own on public.complaint_updates;
create policy complaint_updates_select_civilian_own
on public.complaint_updates
for select
to authenticated
using (
  exists (
    select 1
    from public.complaints c
    where c.id = complaint_updates.complaint_id
      and c.civilian_id = (select auth.uid())
  )
);

drop policy if exists complaint_updates_select_vendor_assigned_verified on public.complaint_updates;
create policy complaint_updates_select_vendor_assigned_verified
on public.complaint_updates
for select
to authenticated
using (
  exists (
    select 1
    from public.complaints c
    join public.vendor_profiles vp
      on vp.profile_id = (select auth.uid())
    where c.id = complaint_updates.complaint_id
      and c.assigned_vendor_id = (select auth.uid())
      and vp.verification_status = 'verified'
  )
);

drop policy if exists complaint_updates_insert_ops on public.complaint_updates;
create policy complaint_updates_insert_ops
on public.complaint_updates
for insert
to authenticated
with check (
  updated_by = (select auth.uid())
  and public.is_ops_user()
  and exists (
    select 1
    from public.complaints c
    where c.id = complaint_updates.complaint_id
      and (
        public.is_admin()
        or c.assigned_worker_id = (select auth.uid())
      )
  )
);

-- ============================================================================
-- SAFE ADMIN SEED FUNCTION (SERVICE-ROLE ONLY)
-- Purpose: Create initial admin profile + admin_profiles row safely from backend.
-- Do NOT expose service_role key in frontend.
-- ============================================================================
create or replace function public.seed_admin_profile(
  p_user_id uuid,
  p_email text,
  p_full_name text,
  p_department text,
  p_zone text
)
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.profiles (
    id, full_name, email, role, status
  ) values (
    p_user_id, coalesce(p_full_name, ''), lower(trim(p_email)), 'admin', 'active'
  )
  on conflict (id) do update set
    full_name = excluded.full_name,
    email = excluded.email,
    role = 'admin',
    status = 'active',
    updated_at = now();

  insert into public.admin_profiles (
    profile_id, department, zone
  ) values (
    p_user_id, coalesce(p_department, ''), coalesce(p_zone, '')
  )
  on conflict (profile_id) do update set
    department = excluded.department,
    zone = excluded.zone,
    updated_at = now();
end;
$$;

revoke all on function public.seed_admin_profile(uuid, text, text, text, text) from public;
revoke all on function public.seed_admin_profile(uuid, text, text, text, text) from anon;
revoke all on function public.seed_admin_profile(uuid, text, text, text, text) from authenticated;
grant execute on function public.seed_admin_profile(uuid, text, text, text, text) to service_role;

-- ============================================================================
-- NOTES
-- 1) Worker creation should be done from secure backend/Edge Function only.
-- 2) Admin seeding should be done via service role (function above or backend).
-- 3) Never place service_role key in mobile/web frontend.
-- ============================================================================
