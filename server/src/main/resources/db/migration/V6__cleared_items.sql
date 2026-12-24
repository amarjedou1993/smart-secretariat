-- What each account swiped out of its own lists. The records themselves stay.
create table cleared (
  account_id text not null references accounts (id) on delete cascade,
  item text not null,
  at bigint not null,
  primary key (account_id, item)
);
