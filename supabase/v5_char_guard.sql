-- 汪汪倖存者 v5：修正「換狗狗就跳出存檔已修正」
-- 原因：伺服器拿「上一份存檔最上層的等級」跟「這一份」比，換成等級較高的狗狗時，看起來像一次升了很多級，
--       就被壓回去，而且會把那隻狗狗的等級改錯。
-- 改法：每隻狗狗用 cid 找到上一份存檔裡的「同一隻」再比；新開的狗狗從 Lv 1 算起；低等級（40 以下）升級比較快，放寬。
-- 在 Supabase → SQL Editor 整份貼上執行一次即可（可重複執行）。需要先執行過 v4_stats_pass.sql。

-- 找上一份存檔裡的同一隻狗狗：先比 cid，舊存檔沒有 cid 就比同一個位置；都找不到＝新狗狗（Lv 1）
create or replace function public.char_prev(o jsonb, c jsonb, idx int) returns jsonb
language plpgsql immutable as $$
declare r jsonb;
begin
  if o is null then return null; end if;
  if jsonb_typeof(o -> 'chars') = 'array' then
    if c ? 'cid' and (c ->> 'cid') is not null then
      select e into r from jsonb_array_elements(o -> 'chars') e where e ->> 'cid' = c ->> 'cid' limit 1;
      if r is not null then return r; end if;
      -- 上一份已經有 cid 卻找不到：新開的狗狗
      if exists (select 1 from jsonb_array_elements(o -> 'chars') e where e ? 'cid') then
        return '{"blv":1,"jlv":1,"reb":0,"para":0}'::jsonb;
      end if;
    end if;
    r := o -> 'chars' -> idx;
    if jsonb_typeof(r) = 'object' then return r; end if;
    return '{"blv":1,"jlv":1,"reb":0,"para":0}'::jsonb;
  end if;
  return o;
end $$;

-- 等級類數值的增加上限（跟同一隻狗狗的上一份比）
create or replace function public.char_cap(oc jsonb, c jsonb, mins numeric) returns jsonb
language plpgsql immutable as $$
declare ov numeric; nv numeric; cap numeric; k text;
begin
  if oc is null then return c; end if;
  foreach k in array array['blv', 'jlv', 'reb', 'para'] loop
    ov := public.jnum(oc, k); nv := public.jnum(c, k);
    cap := case k
      when 'blv'  then greatest(4 + mins / 2, least(40, ov + 25) - ov)
      when 'jlv'  then 10 + mins
      when 'reb'  then 1
      else 5 + mins end;
    if (c ? k) and nv - ov > cap then c := jsonb_set(c, array[k], to_jsonb(ov + floor(cap))); end if;
  end loop;
  return c;
end $$;

-- 存檔檢查（v5：等級類數值改成「同一隻狗狗」前後比較）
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


