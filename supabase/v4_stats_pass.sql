-- 汪汪倖存者 v4：每局戰鬥數據（匿名統計）＋通行證經驗檢查
-- 在 Supabase → SQL Editor 整份貼上執行一次即可（可重複執行）。需要先執行過 security_v3.sql。

create table if not exists public.run_stats (
  id      bigserial primary key,
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  at      timestamptz not null default now(),
  ver     text   check (char_length(ver) <= 16),
  mode    text   check (char_length(mode) <= 16),
  stage   int    check (stage between -1 and 50),
  xt      int,                          -- 聖誕階級（沒有就是 null）
  job     text   check (char_length(job) <= 16),
  blv     int    check (blv between 1 and 99),
  reb     int    check (reb between 0 and 10),
  heat    int    check (heat between 0 and 20),
  win     boolean,
  t       int    check (t between 0 and 7200),     -- 存活秒數
  kills   int    check (kills between 0 and 1000000),
  lvl     int    check (lvl between 0 and 500),    -- 本局等級
  cause   text   check (char_length(cause) <= 40), -- 倒下原因
  build   text   check (char_length(build) <= 16),
  gs      int,                                     -- 戰力
  skills  jsonb  check (pg_column_size(skills) < 2048)
);
create index if not exists run_stats_at on public.run_stats(at);
alter table public.run_stats enable row level security;

drop policy if exists "runs: insert own" on public.run_stats;
create policy "runs: insert own" on public.run_stats for insert to authenticated
  with check (auth.uid() = user_id);
-- 沒有 select policy：玩家讀不到，只有你在 SQL Editor 看得到

-- 防灌資料：同一個玩家 15 秒內只收一筆
create or replace function public.run_stats_guard() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if exists (select 1 from public.run_stats where user_id = new.user_id and at > now() - interval '15 seconds') then
    return null;  -- 靜靜丟掉
  end if;
  new.at := now();
  return new;
end $$;
drop trigger if exists run_stats_guard on public.run_stats;
create trigger run_stats_guard before insert on public.run_stats
  for each row execute function public.run_stats_guard();

-- 通行證經驗：每次上傳增加不能超過合理值（每局最多 150）
create or replace function public.bp_guard() returns trigger
language plpgsql security definer set search_path = public as $$
declare o numeric; n numeric; mins numeric; cap numeric;
begin
  if tg_op <> 'UPDATE' or jsonb_typeof(new.data -> 'bp') <> 'object' then return new; end if;
  n := public.jnum(new.data -> 'bp', 'xp');
  if (old.data -> 'bp' ->> 's') is distinct from (new.data -> 'bp' ->> 's') then o := 0; else o := public.jnum(old.data -> 'bp', 'xp'); end if;
  mins := greatest(1, least(1440, extract(epoch from now() - old.updated_at) / 60));
  cap := 300 + 75 * mins;
  if n - o > cap then
    new.data := jsonb_set(new.data, '{bp,xp}', to_jsonb(o + floor(cap)));
    new.data := jsonb_set(new.data, '{_fix}', to_jsonb(extract(epoch from now())::bigint));
    perform public.cheat(new.user_id, 'save_fix', jsonb_build_object('fixes', jsonb_build_array(jsonb_build_object('k', 'bp', 'old', o, 'new', n, 'cap', floor(cap)))));
  end if;
  return new;
end $$;
drop trigger if exists saves_bp_guard on public.saves;
create trigger saves_bp_guard before update on public.saves
  for each row execute function public.bp_guard();
