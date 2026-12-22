-- Smart Secretariat · first schema.
-- Conventions: ids are opaque text; host_id is the office ('minister' or
-- 'sg'); every editable row has a version, raised at each change; enum values
-- are the same names as in the apps and are checked here too.

create domain office as text check (value in ('minister', 'sg'));
create domain staff_role as text check (value in (
  'minister', 'secretariat', 'reception', 'secretaryGeneral', 'director', 'deputyDirector',
  'adviser', 'chargeDeMission', 'superAdmin', 'sgSecretariat', 'wallScreen'));

-- Pictures (portraits, visitors, first page of a parapheur).
create table files (
  id           text primary key,
  kind         text not null check (kind in ('portrait', 'visit', 'folder')),
  host_id      office,
  content_type text not null,
  bytes        bytea not null,
  created_by   text not null,
  created_at   timestamptz not null
);

-- Directory -----------------------------------------------------------------
create table staff_categories (
  id       text primary key,
  name_fr  text not null,
  name_ar  text not null,
  "order"  int  not null
);
create table directorates (
  id      text primary key,
  name_fr text not null,
  name_ar text not null
);
create table people (
  id              text primary key,
  full_name       text not null,
  title_fr        text not null,
  title_ar        text not null,
  category_id     text not null references staff_categories,
  role            staff_role not null,
  directorate_id  text references directorates,
  photo_url       text,
  office          text,
  extension       text,
  can_be_summoned boolean not null default true,
  active          boolean not null default true,
  version         bigint not null default 0
);
create table photo_requests (
  person_id    text primary key references people,
  person_name  text not null,
  photo        text not null,
  requested_at timestamptz not null
);
create table visitor_categories (
  id                               text primary key,
  name_fr                          text not null,
  name_ar                          text not null,
  priority                         int not null check (priority between 1 and 5),
  alert                            text not null check (alert in ('standard', 'priority', 'special')),
  sound                            text not null default 'standard',
  bypass_do_not_disturb            boolean not null default false,
  notify_secretariat_on_reschedule boolean not null default false
);
create table organs (
  id         text primary key,
  name_fr    text not null,
  name_ar    text not null,
  short_name text,
  head_name  text,
  head_title text,
  phone      text,
  contacts   jsonb not null default '[]',
  active     boolean not null default true,
  version    bigint not null default 0
);

-- Accounts, devices, sessions -------------------------------------------------
create table accounts (
  id                  text primary key,
  kind                text not null check (kind in ('device', 'dashboard')),
  role                staff_role not null,
  person_id           text references people,
  display_name        text not null,
  initials            text not null,
  email               text unique check (email = lower(email)),
  secret_hash         text not null,
  -- The secret was chosen by the super-admin, not by its owner.
  secret_provisional  boolean not null default true,
  failed_attempts     int not null default 0,
  locked_until        timestamptz,
  created_at          timestamptz not null,
  check ((kind = 'dashboard') = (email is not null)),
  check (kind = 'dashboard' or person_id is not null or role = 'wallScreen')
);
-- One-time codes that assign a tablet to an account (only their hash).
create table enrolment_codes (
  code_hash  text primary key,
  account_id text not null unique references accounts on delete cascade,
  expires_at timestamptz not null
);
create table devices (
  id          text primary key,
  account_id  text not null references accounts on delete cascade,
  token_hash  text not null unique,
  name        text not null,
  platform    text,
  version     text,
  locale      text,
  enrolled_at timestamptz not null,
  last_seen   timestamptz not null
);
create table sessions (
  id          text primary key,
  token_hash  text not null unique,
  account_id  text not null references accounts on delete cascade,
  device_id   text references devices on delete cascade,
  created_at  timestamptz not null,
  last_seen   timestamptz not null,
  expires_at  timestamptz not null
);
create index on sessions (account_id);
create index on sessions (expires_at);

-- Agenda and waiting room ----------------------------------------------------
create table appointments (
  id               text primary key,
  host_id          office not null,
  visitor_name     text not null,
  organisation     text,
  category_id      text not null,
  subject          text,
  location         text,
  start            timestamptz not null,
  minutes          int not null check (minutes between 5 and 1440),
  status           text not null check (status in ('scheduled', 'done', 'cancelled')),
  rescheduled_from timestamptz,
  created_by       text,
  audience_id      text,
  on_wall          boolean not null default false,
  series_id        text,
  version          bigint not null default 0
);
create index on appointments (host_id, start);
create index on appointments (series_id) where series_id is not null;

create table visits (
  id             text primary key,
  host_id        office not null,
  visitor_name   text not null,
  organisation   text,
  category_id    text not null,
  purpose        text,
  appointment_id text references appointments,
  arrived_at     timestamptz not null,
  admitted_at    timestamptz,
  status         text not null check (status in ('waiting', 'withHost', 'done', 'left')),
  rank           double precision not null,
  -- The visitor's number, called on the wall screen instead of a name.
  day            date not null,
  ticket         int not null,
  registered_by  text not null,
  photo          text,
  delegation     jsonb not null default '[]',
  version        bigint not null default 0,
  unique (host_id, day, ticket)
);
create index on visits (host_id, arrived_at);

create table notices (
  id             text primary key,
  kind           text not null check (kind in ('rescheduled', 'cancelled', 'delegated', 'added')),
  audience       staff_role not null,
  created_at     timestamptz not null,
  visitor_name   text not null,
  category_id    text,
  appointment_id text,
  "from"         timestamptz,
  "to"           timestamptz,
  read           boolean not null default false,
  note           text,
  link           text
);
create index on notices (audience, created_at desc);

create table summons (
  id           text primary key,
  host_id      office not null,
  to_person_id text not null references people,
  to_name      text not null,
  from_name    text not null,
  urgency      text not null check (urgency in ('normal', 'urgent', 'immediate')),
  note         text,
  created_at   timestamptz not null,
  status       text not null check (status in
    ('sent', 'coming', 'delayed', 'unavailable', 'arrived', 'cancelled')),
  responded_at timestamptz,
  eta_minutes  int
);
create index on summons (host_id, created_at);
create index on summons (to_person_id, created_at);

-- Staff space ------------------------------------------------------------------
-- id: a person, or an office for the availability switch of its head.
create table presence (
  id         text primary key,
  status     text not null check (status in ('office', 'meeting', 'away')),
  updated_at timestamptz not null
);

create table audiences (
  id              text primary key,
  host_id         office not null,
  kind            text not null check (kind in ('audience', 'meeting')),
  from_uid        text not null,
  from_person_id  text not null references people,
  from_name       text not null,
  from_title_fr   text not null,
  from_title_ar   text not null,
  subject         text not null,
  urgent          boolean not null default false,
  minutes         int not null check (minutes between 5 and 1440),
  preferred       jsonb not null default '[]',
  requester_note  text,
  created_at      timestamptz not null,
  status          text not null check (status in
    ('pending', 'accepted', 'proposed', 'declined', 'cancelled')),
  scheduled_start timestamptz,
  note            text,
  decided_by      text,
  decided_at      timestamptz,
  appointment_id  text,
  organ_ids       jsonb not null default '[]',
  attendee_ids    jsonb not null default '[]',
  meeting_id      text,
  version         bigint not null default 0
);
create index on audiences (host_id, created_at desc);
create index on audiences (from_person_id);

create table instructions (
  id            text primary key,
  host_id       office not null,
  group_id      text not null,
  title         text not null,
  details       text,
  to_person_id  text not null references people,
  to_name       text not null,
  from_name     text not null,
  priority      text not null check (priority in ('normal', 'high', 'urgent')),
  due_at        timestamptz,
  created_at    timestamptz not null,
  status        text not null check (status in
    ('sent', 'acknowledged', 'inProgress', 'blocked', 'done', 'validated', 'cancelled')),
  progress_note text,
  review_note   text,
  updated_at    timestamptz,
  version       bigint not null default 0
);
create index on instructions (host_id, created_at desc);
create index on instructions (to_person_id);

create table folders (
  id                  text primary key,
  host_id             office not null,
  subject             text not null,
  from_directorate_id text not null references directorates,
  from_name_fr        text not null,
  from_name_ar        text not null,
  priority            text not null check (priority in ('normal', 'urgent', 'veryUrgent')),
  due_at              timestamptz,
  photo               text,
  note                text,
  received_at         timestamptz not null,
  received_by         text not null,
  status              text not null check (status in ('waiting', 'signed', 'returned', 'handedBack')),
  remark              text,
  decided_at          timestamptz,
  wanted_at           timestamptz,
  brought_at          timestamptz,
  handed_back_at      timestamptz,
  visa_at             timestamptz,
  visa_by             text,
  version             bigint not null default 0
);
create index on folders (host_id, received_at desc);
create index on folders (from_directorate_id);

create table meetings (
  id         text primary key,
  host_id    office not null,
  title      text not null,
  agenda     text,
  location   text,
  start      timestamptz not null,
  minutes    int not null check (minutes between 5 and 1440),
  created_at timestamptz not null,
  created_by text not null,
  invitees   jsonb not null default '[]',
  decisions  jsonb not null default '[]',
  cancelled  boolean not null default false,
  closed_at  timestamptz,
  organ_ids  jsonb not null default '[]',
  guests     jsonb not null default '[]',
  request_id text,
  version    bigint not null default 0
);
create index on meetings (host_id, start desc);
create index on meetings using gin (invitees jsonb_path_ops);

-- Voice calls: state and signalling only, the sound never passes here. ---------
create table calls (
  id          text primary key,
  from_uid    text not null,
  from_line   text not null,
  from_name   text not null,
  to_line     text not null,
  to_name     text not null,
  created_at  timestamptz not null,
  status      text not null check (status in
    ('ringing', 'accepted', 'declined', 'missed', 'busy', 'cancelled', 'ended')),
  answered_at timestamptz,
  ended_at    timestamptz,
  offer       jsonb,
  answer      jsonb
);
create index on calls (created_at);
create table call_candidates (
  seq       bigint generated always as identity primary key,
  call_id   text not null references calls on delete cascade,
  side      text not null check (side in ('caller', 'callee')),
  candidate jsonb not null
);
create index on call_candidates (call_id, side, seq);

-- Installation settings (one row) ------------------------------------------------
create table settings (
  id    int primary key check (id = 1),
  value jsonb not null
);

-- Audit log: written by the server with each action, never changed. -------------
create table audit (
  id         bigint generated always as identity primary key,
  at         timestamptz not null,
  action     text not null,
  area       text not null,
  actor_uid  text not null,
  actor_name text not null,
  target     text not null,
  detail     text
);
create function audit_is_append_only() returns trigger language plpgsql as $$
begin
  raise exception 'the audit log cannot be changed';
end $$;
create trigger audit_append_only before update or delete on audit
  for each row execute function audit_is_append_only();
create trigger audit_no_truncate before truncate on audit
  for each statement execute function audit_is_append_only();
