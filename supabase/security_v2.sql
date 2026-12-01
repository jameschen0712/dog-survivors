-- 汪汪倖存者：防作弊 v2（世界魔王成績、排行榜檢查）
-- 在 Supabase 後台 SQL Editor 整份貼上執行一次即可（重複執行也不會出錯）。
-- 要先執行過 schema.sql。

-- 13) 台灣時間的「今天」與「本週」（週一 0 點換週），跟遊戲裡的算法一樣
create or replace function public.tw_day() returns date
language sql stable as $$ select (now() at time zone 'Asia/Taipei')::date $$;
create or replace function public.tw_week() returns text
language sql stable as $$ select to_char(date_trunc('week', now() at time zone 'Asia/Taipei'), 'YYYY-MM-DD') $$;

-- 14) 世界魔王：每人每天一筆。玩家不能直接讀寫這張表，只能透過下面兩個函式
create table if not exists public.wb_runs (
  user_id    uuid not null references auth.users(id) on delete cascade,
  day        date not null,
  started_at timestamptz not null default now(),
  dmg        bigint,
  flagged    boolean not null default false,
  lv         int,
  reb        int,
  primary key (user_id, day)
);
alter table public.wb_runs enable row level security;
revoke all on public.wb_runs from anon, authenticated;

-- 依等級、轉生估的「不可能超過」的傷害上限（比實測最強配置還寬好幾倍，只擋明顯造假）
create or replace function public.wb_cap(p_lv int, p_reb int) returns bigint
language sql immutable as $$
  select (200000 * power(1 + (least(greatest(coalesce(p_lv, 1), 1), 99) + 20 * least(greatest(coalesce(p_reb, 0), 0), 10)) / 15.0, 2.2))::bigint
$$;

-- 開打時呼叫：登記今天的挑戰（一天只能一次）
create or replace function public.wb_start() returns timestamptz
language plpgsql security definer set search_path = public as $$
declare r public.wb_runs;
begin
  if auth.uid() is null then raise exception 'not logged in'; end if;
  insert into public.wb_runs (user_id, day) values (auth.uid(), public.tw_day())
    on conflict (user_id, day) do nothing;
  select * into r from public.wb_runs where user_id = auth.uid() and day = public.tw_day();
  if r.dmg is not null then raise exception 'already played today'; end if;
  return r.started_at;
end $$;
revoke all on function public.wb_start() from public, anon;
grant execute on function public.wb_start() to authenticated;

-- 打完呼叫：伺服器檢查時間和上限，通過才寫進排行榜
create or replace function public.wb_submit(p_dmg bigint) returns jsonb
language plpgsql security definer set search_path = public as $$
declare
  r public.wb_runs; secs numeric; L int; B int; cap bigint; wk text := public.tw_week(); old bigint;
begin
  if auth.uid() is null then raise exception 'not logged in'; end if;
  select * into r from public.wb_runs where user_id = auth.uid() and day = public.tw_day() for update;
  if not found then raise exception 'no run started today'; end if;
  if r.dmg is not null then raise exception 'already submitted'; end if;
  secs := extract(epoch from now() - r.started_at);
  if p_dmg is null or p_dmg < 0 or secs < 3 or secs > 1800 then raise exception 'invalid run'; end if;
  select lv, reb into L, B from public.leaderboard where user_id = auth.uid();
  -- 上限跟打了多久成比例：打滿 3 分鐘才是全額
  cap := public.wb_cap(L, B);
  cap := least(cap, (cap * greatest(secs, 10) / 180)::bigint);
  update public.wb_runs set dmg = least(p_dmg, cap), flagged = p_dmg > cap, lv = L, reb = B
    where user_id = auth.uid() and day = r.day;
  if p_dmg > cap then return jsonb_build_object('ok', false, 'reason', 'cap'); end if;
  select (w->>'wbv')::bigint into old from public.leaderboard where user_id = auth.uid() and w->>'wbk' = wk;
  if p_dmg > coalesce(old, 0) then
    perform set_config('app.wb_write', '1', true);
    insert into public.leaderboard (user_id, w) values (auth.uid(), jsonb_build_object('wbk', wk, 'wbv', p_dmg))
      on conflict (user_id) do update set w = coalesce(public.leaderboard.w, '{}'::jsonb) || jsonb_build_object('wbk', wk, 'wbv', p_dmg);
    perform set_config('app.wb_write', '', true);
  end if;
  return jsonb_build_object('ok', true, 'week', wk, 'best', greatest(p_dmg, coalesce(old, 0)));
end $$;
revoke all on function public.wb_submit(bigint) from public, anon;
grant execute on function public.wb_submit(bigint) to authenticated;

-- 15) 排行榜守門：
--   * 世界魔王成績（w.wbv / w.wbk）只能由 wb_submit 寫入，玩家自己送的會被忽略
--   * 同一筆資料 5 秒內不能連續更新（擋灌資料）
--   * 無限之塔層數不能突然暴增（大約每 20 秒最多 1 層，至少允許 +10）
create or replace function public.leaderboard_guard() returns trigger
language plpgsql security definer set search_path = public as $$
declare allowed boolean := coalesce(current_setting('app.wb_write', true), '') = '1';
begin
  if tg_table_name = 'leaderboard' and not allowed then
    new.w := (coalesce(new.w, '{}'::jsonb) - 'wbv' - 'wbk')
      || case when tg_op = 'UPDATE' and old.w ? 'wbv'
              then jsonb_build_object('wbv', old.w->'wbv', 'wbk', old.w->'wbk') else '{}'::jsonb end;
  end if;
  if tg_op = 'UPDATE' and not allowed then
    if old.updated_at > now() - interval '5 seconds' then raise exception 'too many updates, slow down'; end if;
    if new.tower > old.tower + greatest(10, extract(epoch from now() - old.updated_at) / 20) then
      new.tower := old.tower;
    end if;
  end if;
  if tg_table_name = 'leaderboard' then
    if coalesce(new.w->>'wt', '') ~ '^\d+$' then
      if (new.w->>'wt')::int > new.tower then new.w := new.w || jsonb_build_object('wt', new.tower); end if;
    end if;
  end if;
  return new;
end $$;
drop trigger if exists leaderboard_guard on public.leaderboard;
create trigger leaderboard_guard before insert or update on public.leaderboard
  for each row execute function public.leaderboard_guard();
drop trigger if exists leaderboard_chars_guard on public.leaderboard_chars;
create trigger leaderboard_chars_guard before insert or update on public.leaderboard_chars
  for each row execute function public.leaderboard_guard();
-- 注意：PostgreSQL 依觸發器名稱字母順序執行；leaderboard_fill（帶入帳號）會先於 leaderboard_guard，
--      所以 guard 看到的 updated_at 已經是 now()，比對要用 old.updated_at。
