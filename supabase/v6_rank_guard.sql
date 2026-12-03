-- 汪汪倖存者 v6：排行榜數值不能超過自己雲端存檔裡的數值
-- 原因：排行榜的等級／轉生／巔峰／塔層是玩家端送上來的，改瀏覽器就能亂填。
-- 改法：寫入排行榜時，拿「同一個帳號的雲端存檔」裡所有狗狗的最高值當上限，超過就壓回上限。
--       存檔本身已經有 saves_guard（v5）擋一次暴增，所以這裡只要對齊存檔即可。
-- 在 Supabase → SQL Editor 整份貼上執行一次即可（可重複執行）。需要先執行過 security_v2.sql、security_v3.sql 與 v5_char_guard.sql。

create or replace function public.rank_caps(uid uuid) returns jsonb
language plpgsql stable security definer set search_path = public as $$
declare d jsonb; c jsonb; mlv numeric := 1; mreb numeric := 0; mpara numeric := 0; mtow numeric := 0;
begin
  select data into d from public.saves where user_id = uid;
  if d is null then return null; end if;
  -- 目前這隻（最上層）
  mlv := greatest(mlv, coalesce(public.jnum(d, 'blv'), 1));
  mreb := greatest(mreb, coalesce(public.jnum(d, 'reb'), 0));
  mpara := greatest(mpara, coalesce(public.jnum(d, 'para'), 0));
  mtow := greatest(mtow, coalesce(public.jnum(d, 'towerBest'), 0));
  -- 其他狗狗
  if jsonb_typeof(d -> 'chars') = 'array' then
    for c in select e from jsonb_array_elements(d -> 'chars') e loop
      if jsonb_typeof(c) <> 'object' then continue; end if;
      mlv := greatest(mlv, coalesce(public.jnum(c, 'blv'), 1));
      mreb := greatest(mreb, coalesce(public.jnum(c, 'reb'), 0));
      mpara := greatest(mpara, coalesce(public.jnum(c, 'para'), 0));
      mtow := greatest(mtow, coalesce(public.jnum(c, 'towerBest'), 0));
    end loop;
  end if;
  return jsonb_build_object('lv', mlv, 'reb', mreb, 'para', mpara, 'tower', mtow);
end $$;
revoke all on function public.rank_caps(uuid) from public, anon, authenticated;

create or replace function public.leaderboard_zcap() returns trigger
language plpgsql security definer set search_path = public as $$
declare m jsonb;
begin
  m := public.rank_caps(new.user_id);
  if m is null then
    -- 沒有雲端存檔：只留最低值
    new.lv := 1; new.reb := 0; new.para := 0; new.tower := 0;
    return new;
  end if;
  new.lv    := least(new.lv,    (m->>'lv')::numeric::int);
  new.reb   := least(new.reb,   (m->>'reb')::numeric::int);
  new.para  := least(new.para,  (m->>'para')::numeric::int);
  new.tower := least(new.tower, (m->>'tower')::numeric::int);
  return new;
end $$;

-- 名稱以 z 開頭：PostgreSQL 依觸發器名稱字母順序執行，這個會排在 leaderboard_guard 之後
drop trigger if exists leaderboard_zcap on public.leaderboard;
create trigger leaderboard_zcap before insert or update on public.leaderboard
  for each row execute function public.leaderboard_zcap();
drop trigger if exists leaderboard_chars_zcap on public.leaderboard_chars;
create trigger leaderboard_chars_zcap before insert or update on public.leaderboard_chars
  for each row execute function public.leaderboard_zcap();
