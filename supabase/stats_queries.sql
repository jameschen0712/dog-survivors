-- 汪汪倖存者：常用統計查詢（在 SQL Editor 貼上任一段執行；預設看最近 7 天）

-- 1) 各關卡勝率、平均存活時間（一般關卡）
select stage, count(*) runs, round(avg(win::int) * 100) win_pct, round(avg(t)) avg_sec, round(avg(blv)) avg_lv
from run_stats where mode = 'stage' and xt is null and at > now() - interval '7 days'
group by stage order by stage;

-- 2) 各職業在各關卡的勝率
select job, stage, count(*) runs, round(avg(win::int) * 100) win_pct, round(avg(kills)) avg_kills
from run_stats where mode = 'stage' and at > now() - interval '7 days'
group by job, stage having count(*) >= 5 order by stage, win_pct desc;

-- 3) 最常見的倒下原因
select stage, cause, count(*) n
from run_stats where not win and cause is not null and at > now() - interval '7 days'
group by stage, cause order by stage, n desc;

-- 4) 招式被選的次數和該招式出現時的勝率
select s.key skill, count(*) runs, round(avg(r.win::int) * 100) win_pct
from run_stats r, jsonb_each(r.skills) s
where r.mode = 'stage' and r.at > now() - interval '7 days'
group by s.key having count(*) >= 10 order by runs desc;

-- 5) 聖誕雪鎮各階級
select xt tier, count(*) runs, round(avg(win::int) * 100) win_pct, round(avg(t)) avg_sec
from run_stats where xt is not null and at > now() - interval '7 days'
group by xt order by xt;

-- 6) 每天玩幾局、幾個玩家
select date(at at time zone 'Asia/Taipei') as d, count(*) runs, count(distinct user_id) players
from run_stats group by 1 order by 1 desc limit 30;
