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
await db.exec(fs.readFileSync('/home/claude/dog-survivors/supabase/security_v3.sql','utf8'));
await db.exec(fs.readFileSync('/home/claude/dog-survivors/supabase/v4_stats_pass.sql','utf8'));
const inv=JSON.stringify(Array.from({length:127},()=>({rar:3,ref:9,star:5})));
const s1=`{"zeny":328000000,"bones":10,"blv":60,"reb":0,"stats":{},"inv":${inv},"eq":{"weapon":{"rar":4,"ref":10,"star":5,"slots":2}}}`;
// first upload (guest -> cloud)
console.log('first', JSON.stringify(await as(`insert into saves(user_id,data) values ('${U}','${s1}') on conflict (user_id) do update set data=excluded.data returning data->'zeny' z, jsonb_array_length(data->'inv') n, data->'eq'->'weapon'->'star' st`)));
await db.exec(`alter table saves disable trigger user; update saves set updated_at=now()-interval '2 minutes'; alter table saves enable trigger user;`);
const s2=s1.replace('328000000','329000000');
console.log('upsert2', JSON.stringify(await as(`insert into saves(user_id,data) values ('${U}','${s2}') on conflict (user_id) do update set data=excluded.data returning data->'zeny' z, jsonb_array_length(data->'inv') n, data->'_fix' f`)));
console.log('log', JSON.stringify(await q(`select kind, detail->'fixes' f from cheat_log`)));
await db.exec(`alter table saves disable trigger user; update saves set updated_at=now()-interval '2 minutes'; alter table saves enable trigger user;`);
const s3=s1.replace('328000000','9999999999');
console.log('cheat', JSON.stringify(await as(`insert into saves(user_id,data) values ('${U}','${s3}') on conflict (user_id) do update set data=excluded.data returning data->'zeny' z, data->'_fix' f`)));
