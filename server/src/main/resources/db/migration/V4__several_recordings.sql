-- A spoken instruction holds one or more recordings: [{file, seconds}], in the order they were made.
alter table instructions add recordings jsonb not null default '[]';
update instructions
  set recordings = jsonb_build_array(jsonb_build_object('file', voice, 'seconds', coalesce(voice_seconds, 1)))
  where voice is not null;
-- Also drops the check and the index that name them.
alter table instructions
  drop column voice,
  drop column voice_seconds,
  add check (title is not null or recordings <> '[]');
create index on instructions using gin (recordings jsonb_path_ops);
