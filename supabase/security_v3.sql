-- 汪汪倖存者 security_v3：伺服器檢查關鍵節點
-- 在 Supabase → SQL Editor 整份貼上執行一次即可（可重複執行）。
-- 需要先執行過 schema.sql 和 security_v2.sql（用到 tw_day()）。

-- 1) 作弊紀錄（玩家看不到，只有後台看得到）
create table if not exists public.cheat_log (
  id      bigserial primary key,
  user_id uuid not null references auth.users(id) on delete cascade,
  at      timestamptz not null default now(),
  kind    text not null,
  detail  jsonb
);
alter table public.cheat_log enable row level security;
-- 不開任何 policy：一般玩家不能讀也不能寫，只有 trigger（security definer）會寫入

create or replace function public.cheat(p_uid uuid, p_kind text, p_detail jsonb) returns void
language sql security definer set search_path = public as $$
  insert into public.cheat_log(user_id, kind, detail) values (p_uid, p_kind, p_detail);
$$;
revoke all on function public.cheat(uuid, text, jsonb) from public, anon, authenticated;

-- 2) 每日次數由伺服器記帳（台灣時間換日）
create table if not exists public.daily_claims (
  user_id uuid not null references auth.users(id) on delete cascade,
  kind    text not null,
  day     date not null,
  n       int  not null default 0,
  primary key (user_id, kind, day)
);
alter table public.daily_claims enable row level security;

-- 每種每日上限（伺服器說了算）
create or replace function public.daily_cap(p_kind text) returns int
language sql immutable as $$
  select case p_kind
    when 'login'   then 1
    when 'sweep'   then 10
    when 'dungeon' then 3
    when 'bone'    then 10
    when 'dig'     then 4
    else 0 end;
$$;

-- 申請使用 p_n 次；成功回傳剩餘次數，次數不夠回傳 -1
create or replace function public.daily_claim(p_kind text, p_n int default 1) returns int
language plpgsql security definer set search_path = public as $$
declare uid uuid := auth.uid(); cap int := public.daily_cap(p_kind); cur int;
begin
  if uid is null then raise exception 'not signed in'; end if;
  if cap <= 0 or p_n < 1 or p_n > cap then return -1; end if;
  insert into public.daily_claims(user_id, kind, day, n) values (uid, p_kind, public.tw_day(), 0)
    on conflict do nothing;
  select n into cur from public.daily_claims where user_id = uid and kind = p_kind and day = public.tw_day() for update;
  if cur + p_n > cap then
    if cur >= cap then perform public.cheat(uid, 'daily_over', jsonb_build_object('kind', p_kind, 'n', p_n)); end if;
    return -1;
  end if;
  update public.daily_claims set n = n + p_n where user_id = uid and kind = p_kind and day = public.tw_day();
  return cap - cur - p_n;
end $$;
grant execute on function public.daily_claim(text, int) to authenticated;

-- 查剩餘次數（不扣）
create or replace function public.daily_left(p_kind text) returns int
language sql security definer set search_path = public as $$
  select public.daily_cap(p_kind) - coalesce((select n from public.daily_claims
    where user_id = auth.uid() and kind = p_kind and day = public.tw_day()), 0);
$$;
grant execute on function public.daily_left(text) to authenticated;

-- 3) 巡邏離線收益：伺服器記上次領取時間，回傳可領的小時數（最多 24）
create table if not exists public.idle_state (
  user_id uuid primary key references auth.users(id) on delete cascade,
  last_at timestamptz not null default now()
);
alter table public.idle_state enable row level security;

create or replace function public.idle_peek() returns double precision
language plpgsql security definer set search_path = public as $$
declare uid uuid := auth.uid(); t timestamptz;
begin
  if uid is null then raise exception 'not signed in'; end if;
  insert into public.idle_state(user_id) values (uid) on conflict do nothing;
  select last_at into t from public.idle_state where user_id = uid;
  return least(24, extract(epoch from now() - t) / 3600.0);
end $$;
grant execute on function public.idle_peek() to authenticated;

create or replace function public.idle_claim() returns double precision
language plpgsql security definer set search_path = public as $$
declare uid uuid := auth.uid(); t timestamptz; h double precision;
begin
  if uid is null then raise exception 'not signed in'; end if;
  insert into public.idle_state(user_id) values (uid) on conflict do nothing;
  select last_at into t from public.idle_state where user_id = uid for update;
  h := least(24, extract(epoch from now() - t) / 3600.0);
  update public.idle_state set last_at = now() where user_id = uid;
  return h;
end $$;
grant execute on function public.idle_claim() to authenticated;

-- 4) 存檔檢查：每次上傳都跟上一份比，增加太多就壓回合理值並記錄
-- 屬性點總數（跟遊戲公式一樣）
create or replace function public.stat_total(p_blv int, p_reb int) returns int
language sql immutable as $$
  select 48 + coalesce((select sum(floor(l / 5) + 3)::int from generate_series(1, greatest(0, p_blv - 1)) l), 0)
         + 60 * least(10, greatest(0, p_reb));
$$;
create or replace function public.stat_spent(p_stats jsonb) returns int
language sql immutable as $$
  select coalesce(sum(c), 0)::int from (
    select (select coalesce(sum(floor((x - 1) / 10) + 2), 0) from generate_series(1, least(99, greatest(1, coalesce((v)::int, 1))) - 1) x) c
    from jsonb_each_text(coalesce(p_stats, '{}'::jsonb)) as e(k, v)
    where e.k in ('str','agi','vit','int','dex','luk') and v ~ '^[0-9]+$'
  ) s;
$$;

create or replace function public.jnum(d jsonb, k text) returns numeric
language sql immutable as $$
  select case when jsonb_typeof(d -> k) = 'number' then (d ->> k)::numeric else 0 end;
$$;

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

drop trigger if exists saves_guard on public.saves;
create trigger saves_guard before insert or update on public.saves
  for each row execute function public.saves_guard();
