import { PGlite } from '@electric-sql/pglite';
import fs from 'fs';
const db = new PGlite();
const q = async (s, p) => { try { const r = await db.query(s, p); return r.rows; } catch (e) { return 'ERR: ' + e.message; } };
await db.exec(`
create schema auth; create table auth.users(id uuid primary key, raw_user_meta_data jsonb);
create or replace function auth.uid() returns uuid language sql stable as $$ select nullif(current_setting('test.uid', true),'')::uuid $$;
create role anon; create role authenticated;
create schema realtime; create table realtime.messages(extension text);
create or replace function realtime.topic() returns text language sql as $$ select ''::text $$;
`);
await db.exec(fs.readFileSync('/home/claude/dog-survivors/supabase/schema.sql','utf8'));
await db.exec(fs.readFileSync('/home/claude/dog-survivors/supabase/security_v2.sql','utf8'));
const U='11111111-1111-1111-1111-111111111111';
await db.exec(`insert into auth.users values ('${U}','{"username":"kuri"}')`);
const as = async (s)=>{await db.exec(`select set_config('test.uid','${U}',false)`);return q(s)};
await db.exec(fs.readFileSync('/home/claude/dog-survivors/supabase/security_v3.sql','utf8'));await db.exec(fs.readFileSync('/home/claude/dog-survivors/supabase/v4_stats_pass.sql','utf8'));
await db.exec(fs.readFileSync('/home/claude/dog-survivors/supabase/stats_queries.sql','utf8').split(';')[0]);
const row=`insert into run_stats(ver,mode,stage,job,blv,reb,heat,win,t,kills,lvl,cause,build,gs,skills) values ('0.69.0','stage',6,'gun2',42,0,0,false,130,800,30,'哈士奇的撞擊','ranged',2500,'{"bolt":5,"arrow":3}') returning id`;
console.log(await as(row)); console.log(await as(row));
await db.exec(`update run_stats set at=now()-interval '1 minute'`); console.log(await as(row));
for (const q of fs.readFileSync('/home/claude/dog-survivors/supabase/stats_queries.sql','utf8').split(';').filter(x=>x.includes('select'))) console.log(JSON.stringify(await q2(q)).slice(0,200));
async function q2(s){try{return (await db.query(s)).rows}catch(e){return 'ERR '+e.message}}
await as(`insert into saves(user_id,data) values ('${U}','{"blv":10,"bp":{"s":"2026-12","xp":100}}')`);
await db.exec(`alter table saves disable trigger user; update saves set updated_at=now()-interval '2 minutes'; alter table saves enable trigger user;`);
console.log('bp cheat', JSON.stringify(await as(`update saves set data='{"blv":10,"bp":{"s":"2026-12","xp":7500}}' where user_id='${U}' returning data`)));
await db.exec(`alter table saves disable trigger user; update saves set updated_at=now()-interval '2 minutes'; alter table saves enable trigger user;`);
console.log('bp ok', JSON.stringify(await as(`update saves set data='{"blv":10,"bp":{"s":"2026-12","xp":300}}' where user_id='${U}' returning data`)));
