-- Three busy years of a whole ministry, on top of the demo data.
-- For load tests only, never on a real database.
\set ON_ERROR_STOP 1
begin;
insert into people select (jsonb_populate_record(p, jsonb_build_object(
    'id', 'load-' || n, 'full_name', 'Agent ' || n, 'version', 0))).*
  from people p, generate_series(1, 500) n where p.id = 'p-adviser';
insert into accounts select (jsonb_populate_record(a, jsonb_build_object(
    'id', 'load-' || n, 'person_id', 'load-' || n, 'role', 'adviser',
    'display_name', 'Agent ' || n, 'email', 'agent' || n || '@demo.mr'))).*
  from accounts a, generate_series(1, 500) n where a.email = 'directeur@demo.mr';

create temp table days as
  select d::date as day, h.host_id, row_number() over () as n
  from generate_series(current_date - 1095, current_date - 1, interval '1 day') d,
       (values ('minister'::office), ('sg'::office)) h(host_id);

insert into appointments (id, host_id, visitor_name, organisation, category_id, subject, start, minutes, status)
  select 'load-a' || n || '-' || k, host_id, 'Visiteur ' || k, 'Organisation ' || k, 'citizen', 'Sujet ' || k,
         day + interval '8 hours' + k * interval '30 minutes', 30, 'done'
  from days, generate_series(1, 12) k;
insert into visits (id, host_id, visitor_name, category_id, arrived_at, admitted_at, status, rank, day, ticket, registered_by)
  select 'load-v' || n || '-' || k, host_id, 'Visiteur ' || k, 'citizen', day + interval '8 hours' + k * interval '15 minutes',
         day + interval '9 hours' + k * interval '15 minutes', 'done', k, day, k, 'load'
  from days, generate_series(1, 25) k;
insert into notices (id, kind, audience, created_at, visitor_name, read)
  select 'load-n' || n || '-' || k, 'added', (case host_id when 'minister' then 'secretariat' else 'sgSecretariat' end)::staff_role,
         day + interval '9 hours', 'Visiteur ' || k, true
  from days, generate_series(1, 10) k;
insert into notices (id, kind, person_id, created_at, visitor_name, read)
  select 'load-p' || n || '-' || k, 'added', 'load-' || (n * 7 + k) % 500 + 1, day + interval '9 hours', 'Visiteur ' || k, true
  from days, generate_series(1, 10) k;
insert into summons (id, host_id, to_person_id, to_name, from_name, urgency, created_at, status)
  select 'load-s' || n || '-' || k, host_id, 'load-' || (n + k) % 500 + 1, 'Agent', 'Ministre', 'normal',
         day + interval '10 hours', 'arrived'
  from days, generate_series(1, 5) k;
insert into instructions (id, host_id, group_id, title, to_person_id, to_name, from_name, priority, created_at, status)
  select 'load-i' || n || '-' || k, host_id, 'load-i' || n, 'Instruction ' || n, 'load-' || (n * 3 + k) % 500 + 1, 'Agent',
         'Ministre', 'normal', day + interval '11 hours', case when day > current_date - 20 then 'inProgress' else 'validated' end
  from days, generate_series(1, 6) k;
insert into folders (id, host_id, subject, from_directorate_id, from_name_fr, from_name_ar, priority, received_at, received_by, status, handed_back_at)
  select 'load-f' || n || '-' || k, host_id, 'Parapheur ' || n, 'heritage', 'Patrimoine', 'التراث', 'normal',
         day + interval '9 hours', 'load', 'handedBack', day + interval '15 hours'
  from days, generate_series(1, 8) k;
insert into meetings (id, host_id, title, start, minutes, created_at, created_by, invitees)
  select 'load-m' || n, host_id, 'Réunion ' || n, day + interval '14 hours', 60, day, 'load',
         (select jsonb_agg(jsonb_build_object('personId', 'load-' || (n * 5 + k) % 500 + 1, 'name', 'Agent',
            'titleFr', 'Conseiller', 'titleAr', 'مستشار', 'response', 'present')) from generate_series(1, 12) k)
  from days;
insert into audit (at, action, area, actor_uid, actor_name, target)
  select day + interval '9 hours' + k * interval '1 minute', 'visitRegistered', 'reception', 'load', 'Secrétariat', 'Visiteur ' || k
  from days, generate_series(1, 120) k;
commit;
\o /dev/null
set client_min_messages = error;
analyze;
