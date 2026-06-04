-- Guest reporting for Madu_Clean + device registration for Madurai_Ops

create extension if not exists pgcrypto;

-- ---------------------------------------------------------------------------
-- Complaints from guests should not require a civilian auth profile.
-- ---------------------------------------------------------------------------
alter table public.complaints
  alter column civilian_id drop not null;

-- ---------------------------------------------------------------------------
-- Guest complaint access + conditional phone verification.
-- ---------------------------------------------------------------------------
create table if not exists public.guest_complaint_access (
  complaint_id uuid primary key references public.complaints(id) on delete cascade,
  phone text not null default '',
  requires_phone_verification boolean not null default false,
  phone_verified_at timestamptz null,
  verification_code_hash text null,
  verification_code_expires_at timestamptz null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists idx_guest_complaint_access_phone
  on public.guest_complaint_access(phone);
create index if not exists idx_guest_complaint_access_requires_phone
  on public.guest_complaint_access(requires_phone_verification, phone_verified_at);

create or replace function public.set_guest_complaint_access_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

drop trigger if exists trg_guest_complaint_access_updated_at
on public.guest_complaint_access;
create trigger trg_guest_complaint_access_updated_at
before update on public.guest_complaint_access
for each row execute function public.set_guest_complaint_access_updated_at();

create or replace function public.submit_guest_complaint(
  p_category text,
  p_title text,
  p_description text,
  p_address text,
  p_ward text,
  p_phone text default '',
  p_priority text default 'medium',
  p_latitude numeric default null,
  p_longitude numeric default null,
  p_photo_url text default null
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_category text;
  v_priority text;
  v_complaint public.complaints%rowtype;
  v_requires_phone_verification boolean;
  v_phone text;
  v_code text;
begin
  if coalesce(trim(p_title), '') = '' then
    raise exception 'Title is required';
  end if;
  if coalesce(trim(p_description), '') = '' then
    raise exception 'Description is required';
  end if;
  if coalesce(trim(p_address), '') = '' then
    raise exception 'Address is required';
  end if;
  if coalesce(trim(p_ward), '') = '' then
    raise exception 'Ward is required';
  end if;

  v_category := lower(coalesce(trim(p_category), 'other'));
  if v_category not in (
    'garbage',
    'drain',
    'construction_waste',
    'stagnant_water',
    'open_burning',
    'illegal_dumping',
    'other'
  ) then
    v_category := 'other';
  end if;

  v_priority := lower(coalesce(trim(p_priority), 'medium'));
  if v_priority not in ('low', 'medium', 'high', 'urgent') then
    v_priority := 'medium';
  end if;

  v_phone := regexp_replace(coalesce(p_phone, ''), '[^0-9+]', '', 'g');
  v_requires_phone_verification := (
    v_priority in ('high', 'urgent')
    or v_category in ('open_burning', 'illegal_dumping')
  );

  insert into public.complaints (
    civilian_id,
    category,
    title,
    description,
    address,
    ward,
    latitude,
    longitude,
    photo_url,
    status,
    priority
  )
  values (
    null,
    v_category,
    trim(p_title),
    trim(p_description),
    trim(p_address),
    trim(p_ward),
    p_latitude,
    p_longitude,
    p_photo_url,
    'submitted',
    v_priority
  )
  returning * into v_complaint;

  if v_requires_phone_verification then
    v_code := lpad((floor(random() * 1000000)::int)::text, 6, '0');
  else
    v_code := null;
  end if;

  insert into public.guest_complaint_access (
    complaint_id,
    phone,
    requires_phone_verification,
    phone_verified_at,
    verification_code_hash,
    verification_code_expires_at
  )
  values (
    v_complaint.id,
    v_phone,
    v_requires_phone_verification,
    case
      when v_requires_phone_verification then null
      else now()
    end,
    case
      when v_code is null then null
      else encode(digest(v_code, 'sha256'), 'hex')
    end,
    case
      when v_code is null then null
      else now() + interval '15 minutes'
    end
  );

  return jsonb_build_object(
    'complaint', to_jsonb(v_complaint),
    'requires_phone_verification', v_requires_phone_verification,
    'phone_verified', not v_requires_phone_verification,
    'verification_code_preview', v_code
  );
end;
$$;

create or replace function public.track_guest_complaint_by_id(
  p_complaint_id uuid
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_complaint public.complaints%rowtype;
  v_access public.guest_complaint_access%rowtype;
  v_details_visible boolean;
  v_updates jsonb;
begin
  select * into v_complaint
  from public.complaints
  where id = p_complaint_id;

  if not found then
    raise exception 'Complaint not found';
  end if;

  select * into v_access
  from public.guest_complaint_access
  where complaint_id = p_complaint_id;

  if not found then
    v_details_visible := true;
    v_updates := '[]'::jsonb;
    return jsonb_build_object(
      'complaint',
      to_jsonb(v_complaint),
      'requires_phone_verification', false,
      'phone_verified', true,
      'details_visible', true,
      'updates', v_updates
    );
  end if;

  v_details_visible := (
    not v_access.requires_phone_verification
    or v_access.phone_verified_at is not null
  );

  if v_details_visible then
    select coalesce(
      jsonb_agg(
        jsonb_build_object(
          'id', cu.id,
          'complaint_id', cu.complaint_id,
          'old_status', cu.old_status,
          'new_status', cu.new_status,
          'note', cu.note,
          'created_at', cu.created_at
        )
        order by cu.created_at desc
      ),
      '[]'::jsonb
    )
    into v_updates
    from public.complaint_updates cu
    where cu.complaint_id = p_complaint_id;
  else
    v_updates := '[]'::jsonb;
  end if;

  return jsonb_build_object(
    'complaint',
    jsonb_build_object(
      'id', v_complaint.id,
      'category', v_complaint.category,
      'title', v_complaint.title,
      'description', case when v_details_visible then v_complaint.description else '' end,
      'address', case when v_details_visible then v_complaint.address else '' end,
      'ward', v_complaint.ward,
      'status', v_complaint.status,
      'priority', v_complaint.priority,
      'created_at', v_complaint.created_at,
      'updated_at', v_complaint.updated_at
    ),
    'requires_phone_verification', v_access.requires_phone_verification,
    'phone_verified', v_access.phone_verified_at is not null,
    'details_visible', v_details_visible,
    'updates', v_updates
  );
end;
$$;

create or replace function public.verify_guest_complaint_phone(
  p_complaint_id uuid,
  p_phone text,
  p_code text
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_access public.guest_complaint_access%rowtype;
  v_phone text;
  v_hash text;
begin
  select * into v_access
  from public.guest_complaint_access
  where complaint_id = p_complaint_id;

  if not found then
    return jsonb_build_object(
      'verified', false,
      'message', 'Complaint not found'
    );
  end if;

  if not v_access.requires_phone_verification then
    return jsonb_build_object(
      'verified', true,
      'message', 'Phone verification not required'
    );
  end if;

  if v_access.phone_verified_at is not null then
    return jsonb_build_object(
      'verified', true,
      'message', 'Phone already verified'
    );
  end if;

  if v_access.verification_code_expires_at is null
     or now() > v_access.verification_code_expires_at then
    return jsonb_build_object(
      'verified', false,
      'message', 'Verification code expired'
    );
  end if;

  v_phone := regexp_replace(coalesce(p_phone, ''), '[^0-9+]', '', 'g');
  if v_phone = '' or v_phone <> v_access.phone then
    return jsonb_build_object(
      'verified', false,
      'message', 'Phone number does not match complaint record'
    );
  end if;

  v_hash := encode(digest(coalesce(trim(p_code), ''), 'sha256'), 'hex');
  if coalesce(v_access.verification_code_hash, '') = '' or v_hash <> v_access.verification_code_hash then
    return jsonb_build_object(
      'verified', false,
      'message', 'Invalid verification code'
    );
  end if;

  update public.guest_complaint_access
  set
    phone_verified_at = now(),
    verification_code_hash = null,
    verification_code_expires_at = null
  where complaint_id = p_complaint_id;

  return jsonb_build_object(
    'verified', true,
    'message', 'Phone verified successfully'
  );
end;
$$;

revoke all on function public.submit_guest_complaint(text, text, text, text, text, text, text, numeric, numeric, text) from public;
revoke all on function public.track_guest_complaint_by_id(uuid) from public;
revoke all on function public.verify_guest_complaint_phone(uuid, text, text) from public;

grant execute on function public.submit_guest_complaint(text, text, text, text, text, text, text, numeric, numeric, text) to anon;
grant execute on function public.submit_guest_complaint(text, text, text, text, text, text, text, numeric, numeric, text) to authenticated;
grant execute on function public.track_guest_complaint_by_id(uuid) to anon;
grant execute on function public.track_guest_complaint_by_id(uuid) to authenticated;
grant execute on function public.verify_guest_complaint_phone(uuid, text, text) to anon;
grant execute on function public.verify_guest_complaint_phone(uuid, text, text) to authenticated;

alter table public.guest_complaint_access enable row level security;

drop policy if exists guest_complaint_access_select_admin on public.guest_complaint_access;
create policy guest_complaint_access_select_admin
on public.guest_complaint_access
for select
to authenticated
using (public.is_admin());

-- ---------------------------------------------------------------------------
-- Ops device-based registration.
-- ---------------------------------------------------------------------------
create table if not exists public.ops_device_registrations (
  device_id text primary key,
  profile_id uuid not null references public.profiles(id) on delete cascade,
  role text not null check (role in ('admin', 'worker')),
  device_label text not null default '',
  registered_at timestamptz not null default now(),
  last_seen_at timestamptz not null default now(),
  revoked_at timestamptz null
);

create index if not exists idx_ops_device_registrations_profile_id
  on public.ops_device_registrations(profile_id);
create index if not exists idx_ops_device_registrations_last_seen
  on public.ops_device_registrations(last_seen_at desc);

create or replace function public.register_ops_device(
  p_device_id text,
  p_device_label text default ''
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_user_id uuid;
  v_profile public.profiles%rowtype;
  v_existing public.ops_device_registrations%rowtype;
begin
  v_user_id := auth.uid();
  if v_user_id is null then
    raise exception 'Authentication required';
  end if;
  if coalesce(trim(p_device_id), '') = '' then
    raise exception 'Device ID is required';
  end if;

  select * into v_profile
  from public.profiles
  where id = v_user_id;

  if not found then
    raise exception 'Profile not found';
  end if;
  if v_profile.role not in ('admin', 'worker') then
    raise exception 'Only worker/admin roles can register devices';
  end if;
  if v_profile.status <> 'active' then
    raise exception 'Account is not active';
  end if;

  select * into v_existing
  from public.ops_device_registrations
  where device_id = trim(p_device_id);

  if found and v_existing.profile_id <> v_user_id and v_existing.revoked_at is null then
    raise exception 'This device is already registered to a different account';
  end if;

  insert into public.ops_device_registrations (
    device_id,
    profile_id,
    role,
    device_label,
    registered_at,
    last_seen_at,
    revoked_at
  )
  values (
    trim(p_device_id),
    v_user_id,
    v_profile.role,
    coalesce(trim(p_device_label), ''),
    now(),
    now(),
    null
  )
  on conflict (device_id)
  do update set
    profile_id = excluded.profile_id,
    role = excluded.role,
    device_label = excluded.device_label,
    last_seen_at = now(),
    revoked_at = null;

  return jsonb_build_object(
    'registered', true,
    'device_id', trim(p_device_id),
    'profile_id', v_user_id,
    'role', v_profile.role
  );
end;
$$;

create or replace function public.get_ops_device_registration(
  p_device_id text
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_user_id uuid;
  v_profile public.profiles%rowtype;
  v_device public.ops_device_registrations%rowtype;
begin
  v_user_id := auth.uid();
  if v_user_id is null then
    raise exception 'Authentication required';
  end if;
  if coalesce(trim(p_device_id), '') = '' then
    raise exception 'Device ID is required';
  end if;

  select * into v_profile
  from public.profiles
  where id = v_user_id;

  if not found then
    raise exception 'Profile not found';
  end if;
  if v_profile.role not in ('admin', 'worker') then
    raise exception 'Only worker/admin roles can access device registration';
  end if;

  select * into v_device
  from public.ops_device_registrations
  where device_id = trim(p_device_id)
    and profile_id = v_user_id
    and revoked_at is null;

  if not found then
    return jsonb_build_object(
      'registered', false
    );
  end if;

  update public.ops_device_registrations
  set last_seen_at = now()
  where device_id = v_device.device_id;

  return jsonb_build_object(
    'registered', true,
    'device_id', v_device.device_id,
    'profile_id', v_device.profile_id,
    'role', v_device.role,
    'last_seen_at', now()
  );
end;
$$;

revoke all on function public.register_ops_device(text, text) from public;
revoke all on function public.get_ops_device_registration(text) from public;

grant execute on function public.register_ops_device(text, text) to authenticated;
grant execute on function public.get_ops_device_registration(text) to authenticated;

alter table public.ops_device_registrations enable row level security;

drop policy if exists ops_device_select_own on public.ops_device_registrations;
create policy ops_device_select_own
on public.ops_device_registrations
for select
to authenticated
using (profile_id = auth.uid());

drop policy if exists ops_device_insert_own on public.ops_device_registrations;
create policy ops_device_insert_own
on public.ops_device_registrations
for insert
to authenticated
with check (profile_id = auth.uid());

drop policy if exists ops_device_update_own on public.ops_device_registrations;
create policy ops_device_update_own
on public.ops_device_registrations
for update
to authenticated
using (profile_id = auth.uid())
with check (profile_id = auth.uid());

drop policy if exists ops_device_select_admin on public.ops_device_registrations;
create policy ops_device_select_admin
on public.ops_device_registrations
for select
to authenticated
using (public.is_admin());
