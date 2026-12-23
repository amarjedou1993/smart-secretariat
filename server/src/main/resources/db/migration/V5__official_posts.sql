-- The official organigramme: each part of the ministry with its services and its posts.
-- posts: [{id, titleFr, titleAr, categoryId, seats}]; a person holds one through post_id.
alter table directorates
  add "order" int not null default 0,
  add services jsonb not null default '[]',
  add posts jsonb not null default '[]',
  add ar_to_check boolean not null default false;
create index on directorates using gin (posts jsonb_path_ops);
alter table people add post_id text;
create index on people (post_id) where active;
