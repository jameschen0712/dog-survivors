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

-- 修正：裝備升星上限是 ★5（v3 誤寫成 ★3），重新定義存檔檢查
create or replace function public.saves_guard() returns trigger
language plpgsql security definer set search_path = public as $$
declare
  o jsonb := case when tg_op = 'UPDATE' then old.data else null end;
  ou timestamptz := case when tg_op = 'UPDATE' then old.updated_at else null end;
  d jsonb := new.data;
  mins numeric := 0;
  fixes jsonb := '[]'::jsonb;
  k text; cap numeric; ov numeric; nv numeric;
  it jsonb; bad int := 0; arr jsonb; i int;
begin
  -- upsert 會先觸發 INSERT：已經有存檔時，拿現有那份當「上一份」
  if o is null then
    select data, updated_at into o, ou from public.saves where user_id = new.user_id;
  end if;
  if o is not null then mins := greatest(1, least(1440, extract(epoch from now() - ou) / 60)); end if;
  -- 4a) 數值增加上限（每次上傳相對上一份）
  if o is not null then
    for k, cap in select * from (values
        ('zeny',    2000000 + 3000000 * mins),
        ('bones',   300 + 40 * mins),
        ('blv',     3 + mins / 3),
        ('jlv',     5 + mins / 2),
        ('reb',     1),
        ('para',    5 + mins),
        ('xbell',   100 + 40 * mins),
        ('raidTok', 30 + 6 * mins),
        ('pieces',  50 + 10 * mins)
      ) v(k, cap)
    loop
      ov := public.jnum(o, k); nv := public.jnum(d, k);
      if nv - ov > cap then
        d := jsonb_set(d, array[k], to_jsonb(ov + floor(cap)));
        fixes := fixes || jsonb_build_object('k', k, 'old', ov, 'new', nv, 'cap', floor(cap));
      end if;
    end loop;
  else
    -- 第一次上傳（訪客註冊）：絕對上限
    if public.jnum(d, 'zeny') > 1000000000 then
      fixes := fixes || jsonb_build_object('k', 'zeny', 'new', public.jnum(d, 'zeny'), 'cap', 1000000000);
      d := jsonb_set(d, '{zeny}', to_jsonb(1000000000));
    end if;
    if public.jnum(d, 'bones') > 20000 then
      fixes := fixes || jsonb_build_object('k', 'bones', 'new', public.jnum(d, 'bones'), 'cap', 20000);
      d := jsonb_set(d, '{bones}', to_jsonb(20000));
    end if;
  end if;

  -- 4b) 等級和轉生的絕對上限
  if public.jnum(d, 'blv') > 99 then d := jsonb_set(d, '{blv}', '99'); fixes := fixes || '{"k":"blv>99"}'; end if;
  if public.jnum(d, 'reb') > 10 then d := jsonb_set(d, '{reb}', '10'); fixes := fixes || '{"k":"reb>10"}'; end if;
  if public.jnum(d, 'jlv') > 60 then d := jsonb_set(d, '{jlv}', '60'); fixes := fixes || '{"k":"jlv>60"}'; end if;

  -- 4c) 屬性點不能超過等級給的總數：超過就全部退回（重新配點）
  if public.stat_spent(d -> 'stats') > public.stat_total(public.jnum(d, 'blv')::int, public.jnum(d, 'reb')::int) then
    fixes := fixes || jsonb_build_object('k', 'stats', 'spent', public.stat_spent(d -> 'stats'),
      'total', public.stat_total(public.jnum(d, 'blv')::int, public.jnum(d, 'reb')::int));
    d := jsonb_set(d, '{stats}', '{}'::jsonb);
  end if;

  -- 4d) 裝備：精煉 ≤ 10、星 ≤ 5、稀有度 ≤ 7、插槽 ≤ 3；背包 ≤ 120 件
  for arr in select x from (values (d -> 'inv')) v(x) loop
    if jsonb_typeof(arr) = 'array' then
      if jsonb_array_length(arr) > 300 then
        perform public.cheat(new.user_id, 'save_note', jsonb_build_object('k', 'inv', 'n', jsonb_array_length(arr)));
      end if;
    end if;
  end loop;
  select count(*) into bad from (
    select e from jsonb_array_elements(case when jsonb_typeof(d -> 'inv') = 'array' then d -> 'inv' else '[]' end) e
    union all
    select value from jsonb_each(case when jsonb_typeof(d -> 'eq') = 'object' then d -> 'eq' else '{}' end)
  ) a(e)
  where jsonb_typeof(e) = 'object' and (public.jnum(e, 'ref') > 10 or public.jnum(e, 'star') > 5
     or public.jnum(e, 'rar') > 7 or public.jnum(e, 'slots') > 3);
  if bad > 0 then
    fixes := fixes || jsonb_build_object('k', 'items', 'bad', bad);
    -- 壓回上限
    d := jsonb_set(d, '{inv}', coalesce((select jsonb_agg(
           case when jsonb_typeof(e) = 'object' then e
             || jsonb_build_object('ref', least(10, public.jnum(e, 'ref')), 'star', least(5, public.jnum(e, 'star')),
                                   'rar', least(7, public.jnum(e, 'rar')), 'slots', least(3, public.jnum(e, 'slots')))
           else e end)
         from jsonb_array_elements(case when jsonb_typeof(d -> 'inv') = 'array' then d -> 'inv' else '[]' end) e), '[]'::jsonb));
    if jsonb_typeof(d -> 'eq') = 'object' then
      d := jsonb_set(d, '{eq}', coalesce((select jsonb_object_agg(key,
             case when jsonb_typeof(value) = 'object' then value
               || jsonb_build_object('ref', least(10, public.jnum(value, 'ref')), 'star', least(5, public.jnum(value, 'star')),
                                     'rar', least(7, public.jnum(value, 'rar')), 'slots', least(3, public.jnum(value, 'slots')))
             else value end) from jsonb_each(d -> 'eq')), '{}'::jsonb));
    end if;
  end if;

  if jsonb_array_length(fixes) > 0 then
    perform public.cheat(new.user_id, 'save_fix', jsonb_build_object('op', tg_op, 'mins', mins, 'fixes', fixes, 'ver', new.game_version));
    d := jsonb_set(d, '{_fix}', to_jsonb(extract(epoch from now())::bigint));
  end if;
  new.data := d;
  return new;
end $$;


-- 一次性修復：舊版檢查把「已經有存檔的上傳」誤當成第一次上傳，壓低了金幣／背包／裝備星數。
-- 把這些玩家的存檔時間往前調一天，下次遊戲上傳時就能用手機上完整的資料蓋回來（只影響被誤判過的玩家）。
alter table public.saves disable trigger user;
update public.saves set updated_at = now() - interval '1 day'
 where user_id in (select distinct user_id from public.cheat_log where detail->>'op' = 'INSERT' and at < now());
alter table public.saves enable trigger user;
