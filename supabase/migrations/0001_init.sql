create table members (
  telegram_user_id bigint primary key,
  first_name text, last_name text, username text, display_name text, avatar_key text,
  is_hidden boolean not null default false
);
create table photos (
  id bigint generated always as identity primary key,
  chat_id bigint not null,
  message_id bigint not null,
  user_id bigint not null references members,
  sent_at timestamptz not null,
  local_time timestamp generated always as (sent_at at time zone 'Europe/Stockholm') stored,
  media_group_id text,
  tg_file_id text, file_size int, width int, height int, storage_key text, thumb_key text,
  source text not null check (source in ('bot','import')),
  status text not null default 'pending' check (status in ('pending','uploaded','failed')),
  attempts int not null default 0, last_error text, next_retry_at timestamptz,
  is_hidden boolean not null default false,
  unique (source, chat_id, message_id)
);
create index on photos (user_id, local_time);
create index on photos (local_time);
create index on photos (chat_id, user_id, sent_at);

-- Vanlig grupp: exportens meddelande-ID skiljer sig från botens.
-- Samma avsändare och sekund från den andra källan är därför en dubblett.
create function skip_cross_source() returns trigger language plpgsql as $$
begin
  if exists (select 1 from photos p where p.chat_id = new.chat_id and p.user_id = new.user_id
             and p.sent_at = new.sent_at and p.source <> new.source) then
    return null;
  end if;
  return new;
end $$;
create trigger photos_dedupe before insert on photos for each row execute function skip_cross_source();

create table import_runs (
  id bigint generated always as identity primary key,
  started_at timestamptz not null default now(), finished_at timestamptz,
  total int, imported int, duplicates int, failed int
);
create table bot_state (id int primary key default 1 check (id = 1), last_update_at timestamptz, last_error text);

-- Ett inlägg räknas en gång, även om det är ett album.
create view posts with (security_invoker = true) as
  select distinct on (p.chat_id, p.source, coalesce(p.media_group_id, p.message_id::text))
         p.user_id, p.sent_at, p.local_time, p.local_time::date as day
  from photos p join members m on m.telegram_user_id = p.user_id
  where not p.is_hidden and not m.is_hidden
  order by p.chat_id, p.source, coalesce(p.media_group_id, p.message_id::text), p.sent_at;

create function leaderboard(from_day date, to_day date)
returns table (user_id bigint, total bigint, share numeric, place bigint)
language sql stable as $$
  select user_id, count(*), round(100 * count(*) / sum(count(*)) over (), 1),
         rank() over (order by count(*) desc)
  from posts where day between from_day and to_day group by user_id
$$;

create view streaks with (security_invoker = true) as
  with d as (select distinct user_id, day from posts),
  g as (select user_id, day, day - (row_number() over (partition by user_id order by day))::int as grp from d)
  select user_id, min(day) as first_day, max(day) as last_day, count(*) as length
  from g group by user_id, grp;

-- Ingen åtkomst för publika nycklar: bara servern läser.
alter table members enable row level security;
alter table photos enable row level security;
alter table import_runs enable row level security;
alter table bot_state enable row level security;
