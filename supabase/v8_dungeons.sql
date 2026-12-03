-- 汪汪倖存者 v8：新增素材副本（升階石副本、深淵副本）的每日次數
-- 在 Supabase → SQL Editor 整份貼上執行一次即可（可重複執行）。
create or replace function public.daily_cap(p_kind text) returns int
language sql immutable as $$
  select case p_kind
    when 'login'   then 1
    when 'sweep'   then 10
    when 'dungeon' then 3
    when 'dasc'    then 2
    when 'dvoid'   then 2
    when 'bone'    then 10
    when 'dig'     then 4
    else 0 end;
$$;
