-- The features of Amar's MVP brief that came after the first schema.

-- The Minister's chief of staff ("Directeur de Cabinet").
alter domain staff_role drop constraint staff_role_check;
alter domain staff_role add constraint staff_role_check check (value in (
  'minister', 'secretariat', 'reception', 'secretaryGeneral', 'director', 'deputyDirector',
  'adviser', 'chargeDeMission', 'superAdmin', 'sgSecretariat', 'wallScreen', 'cabinetDirector'));

-- The office an adviser or a chargé de mission works for.
alter table people add attached_to office;

-- What the super-admin entrusts to a named person, besides their role.
create table grants (
  person_id  text not null references people on delete cascade,
  permission text not null check (permission in ('protocol', 'speeches')),
  host_id    office not null,
  primary key (person_id, permission, host_id)
);

-- "Autre" asks who the visitor is, in free text.
alter table visitor_categories add needs_detail boolean not null default false;
insert into visitor_categories
  (id, name_fr, name_ar, priority, alert, sound, bypass_do_not_disturb,
   notify_secretariat_on_reschedule, needs_detail) values
  ('staff', 'Personnel', 'موظف', 3, 'standard', 'standard', false, false, false),
  ('other', 'Autre', 'أخرى', 2, 'standard', 'standard', false, false, true)
on conflict (id) do nothing;

alter table visits
  add urgent          boolean not null default false,
  add category_detail text;

-- An event outside the ministry has a title (visitor_name) and no category.
alter table appointments
  alter category_id drop not null,
  add kind            text not null default 'visit'
    check (kind in ('visit', 'mission', 'protocol', 'ceremony', 'outsideMeeting')),
  add urgent          boolean not null default false,
  add category_detail text,
  add notes           text,
  add speech_wanted   boolean not null default false,
  add check (kind <> 'visit' or category_id is not null);

alter table meetings
  add urgent        boolean not null default false,
  add speech_wanted boolean not null default false;

-- A notice is for an office's role, or for one person.
alter table notices
  alter audience drop not null,
  add person_id text references people,
  add urgent    boolean not null default false,
  add check ((audience is null) <> (person_id is null)),
  drop constraint notices_kind_check,
  add constraint notices_kind_check check (kind in
    ('rescheduled', 'cancelled', 'delegated', 'added', 'speechAdded', 'speechMissing'));
create index on notices (person_id, created_at desc) where person_id is not null;

alter table files
  drop constraint files_kind_check,
  add constraint files_kind_check check (kind in ('portrait', 'visit', 'folder', 'speech', 'voice'));

-- Every version of a speech is kept; the highest number is the current one.
create table speeches (
  id               text primary key,
  host_id          office not null,
  appointment_id   text references appointments,
  meeting_id       text references meetings,
  file             text not null,
  name             text not null,
  urgent           boolean not null,
  number           int not null,
  uploaded_by      text not null,
  uploaded_by_name text not null,
  uploaded_at      timestamptz not null,
  check ((appointment_id is null) <> (meeting_id is null)),
  unique (appointment_id, number),
  unique (meeting_id, number)
);
create index on speeches (host_id, uploaded_at desc);
create index on speeches (file);

-- A spoken instruction may have no title.
alter table instructions
  alter title drop not null,
  add voice         text,
  add voice_seconds int check (voice_seconds between 1 and 600),
  add check (title is not null or voice is not null);
create index on instructions (voice) where voice is not null;

-- "Faire venir": the head may also call his own secretary, who is not a person of the directory.
alter table summons
  alter to_person_id drop not null,
  add to_desk boolean not null default false,
  add check (to_desk = (to_person_id is null));

-- Do Not Disturb ends by itself at this time.
alter table presence add until timestamptz;

create table folder_steps (
  id         bigint generated always as identity primary key,
  folder_id  text not null references folders,
  at         timestamptz not null,
  action     text not null,
  actor_name text not null,
  detail     text
);
create index on folder_steps (folder_id, id);

-- What was already announced. Moving the event makes it due again.
create table reminders_sent (
  event_id text not null,
  what     text not null check (what in ('event', 'speech')),
  start    timestamptz not null,
  primary key (event_id, what, start)
);

-- Each account's own choices, and the boxes of each screen.
create table preferences (
  account_id text primary key references accounts on delete cascade,
  value      jsonb not null
);
create table layouts (
  account_id text not null references accounts on delete cascade,
  device_id  text references devices on delete cascade,
  screen     text not null,
  boxes      jsonb not null,
  unique nulls not distinct (account_id, device_id, screen)
);
