-- 汪汪倖存者 v7：Base Lv 上限從 99 開到 300
-- ⚠️ 一定要「先」執行這份，遊戲才能上新版；不然伺服器會把 Lv 100 以上的存檔壓回 99。
-- 改了什麼：
--   1) 存檔檢查：Base Lv 上限 99 → 300
--   2) 屬性點總數：Lv 99 以後每級 +8 點（跟遊戲公式一樣）
--   3) 排行榜：等級欄位允許到 300；排名分數改成「轉生 → 等級 → 巔峰」不會互相蓋過
-- 在 Supabase → SQL Editor 整份貼上執行一次即可（可重複執行）。需要先執行過 v5_char_guard.sql、v6_rank_guard.sql。

-- 1) 屬性點總數
create or replace function public.stat_total(p_blv int, p_reb int) returns int
language sql immutable as $$
  select 48 + coalesce((select sum(floor(l / 5) + 3)::int from generate_series(1, least(99, greatest(1, p_blv)) - 1) l), 0)
         + 8 * greatest(0, p_blv - 99)
         + 60 * least(10, greatest(0, p_reb));
$$;

-- 2) 排行榜等級上限 99 → 300（找出舊的 lv 檢查條件拿掉，再加新的）
do $$
declare r record;
begin
  for r in select c.conrelid::regclass as t, c.conname from pg_constraint c
           where c.contype = 'c' and c.conrelid in ('public.leaderboard'::regclass, 'public.leaderboard_chars'::regclass)
             and pg_get_constraintdef(c.oid) like '%lv >= 1%' and pg_get_constraintdef(c.oid) like '%lv <= 99%'
  loop
    execute format('alter table %s drop constraint %I', r.t, r.conname);
  end loop;
end $$;
alter table public.leaderboard drop constraint if exists leaderboard_lv300;
alter table public.leaderboard add constraint leaderboard_lv300 check (lv between 1 and 300);
alter table public.leaderboard_chars drop constraint if exists leaderboard_chars_lv300;
alter table public.leaderboard_chars add constraint leaderboard_chars_lv300 check (lv between 1 and 300);

-- 2b) 世界魔王傷害上限也跟著等級上限放寬
create or replace function public.wb_cap(p_lv int, p_reb int) returns bigint
language sql immutable as $$
  select (200000 * power(1 + (least(greatest(coalesce(p_lv, 1), 1), 300) + 20 * least(greatest(coalesce(p_reb, 0), 0), 10)) / 15.0, 2.2))::bigint
$$;

-- 3) 排名分數：轉生 × 10 億 + 等級 × 100 萬 + 巔峰（最多 999999）
alter table public.leaderboard drop column if exists score;
alter table public.leaderboard add column score bigint generated always as (reb::bigint * 1000000000 + lv::bigint * 1000000 + least(para, 999999)) stored;
create index if not exists leaderboard_score on public.leaderboard (score desc);
alter table public.leaderboard_chars drop column if exists score;
alter table public.leaderboard_chars add column score bigint generated always as (reb::bigint * 1000000000 + lv::bigint * 1000000 + least(para, 999999)) stored;
create index if not exists leaderboard_chars_score on public.leaderboard_chars (score desc);

-- 存檔檢查（v7：Base Lv 上限 99 → 300，其他跟 v5 一樣）
create or replace function public.saves_guard() returns trigger
language plpgsql security definer set search_path = public as $$
declare
  o jsonb := case when tg_op = 'UPDATE' then old.data else null end;
  ou timestamptz := case when tg_op = 'UPDATE' then old.updated_at else null end;
  d jsonb := new.data;
  mins numeric := 0;
  fixes jsonb := '[]'::jsonb;
  k text; cap numeric; ov numeric; nv numeric;
  it jsonb; bad int := 0; arr jsonb; i int; oc jsonb; nc jsonb;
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

  -- 4a2) 等級類（blv/jlv/reb/para）：每隻狗狗跟「上一份存檔裡的同一隻」比，換狗狗不會被誤判
  if jsonb_typeof(d -> 'chars') = 'array' then
    for i in 0 .. jsonb_array_length(d -> 'chars') - 1 loop
      it := d -> 'chars' -> i;
      if jsonb_typeof(it) <> 'object' then continue; end if;
      oc := public.char_prev(o, it, i);
      nc := public.char_cap(oc, it, mins);
      if nc <> it then
        d := jsonb_set(d, array['chars', i::text], nc);
        fixes := fixes || jsonb_build_object('k', 'char', 'i', i, 'old', oc - 'inv' - 'eq' - 'stats' - 'tal' - 'builds', 'new', it - 'inv' - 'eq' - 'stats' - 'tal' - 'builds');
      end if;
    end loop;
    -- 目前這隻（最上層的 blv…）跟 chars[slot] 對齊
    it := d -> 'chars' -> coalesce(public.jnum(d, 'slot')::int, 0);
    if jsonb_typeof(it) = 'object' then
      foreach k in array array['blv', 'jlv', 'reb', 'para'] loop
        if public.jnum(d, k) > public.jnum(it, k) then d := jsonb_set(d, array[k], to_jsonb(public.jnum(it, k))); fixes := fixes || jsonb_build_object('k', 'top_' || k); end if;
      end loop;
    end if;
  elsif o is not null then
    nc := public.char_cap(o, d, mins);
    if nc <> d then fixes := fixes || jsonb_build_object('k', 'lv'); d := nc; end if;
  end if;

  -- 4b) 等級和轉生的絕對上限
  if public.jnum(d, 'blv') > 300 then d := jsonb_set(d, '{blv}', '300'); fixes := fixes || '{"k":"blv>300"}'; end if;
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


