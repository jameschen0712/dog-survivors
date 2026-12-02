import asyncio
from playwright.async_api import async_playwright
SRC=open('/home/claude/sprout-survivors/index.html').read().replace("let againGo=null;","let againGo=null;window.__E=s=>eval(s);",1)
async def main():
    async with async_playwright() as p:
        b=await p.chromium.launch(executable_path='/usr/bin/google-chrome',args=['--no-sandbox'])
        pg=await (await b.new_context(viewport={'width':390,'height':844})).new_page()
        async def h(route):
            u=route.request.url
            if 'supabase.co' in u or '.mp3' in u: return await route.abort()
            if u.split('?')[0].rstrip('/').endswith(':8123') or 'nolang' in u: return await route.fulfill(body=SRC,content_type='text/html')
            await route.continue_()
        await pg.route('**/*',h);errs=[];pg.on('pageerror',lambda e:errs.append(str(e)[:200]))
        await pg.goto('http://localhost:8123/?nolang');await pg.wait_for_timeout(900)
        r=await pg.evaluate("__E(`const out=[];const oh=hurt;let H;hurt=function(e,d,...a){if(!e.boss&&d>0&&!e.dead){e._h=(e._h||0)+1;H.n++;H.d+=d;H.mx=Math.max(H.mx,d)}const r=oh.call(this,e,d,...a);if(!e.boss&&e.dead&&!e._c){e._c=1;H.k++;if(e._h===1)H.k1++}return r};for(const cfg of [{x:0,st:6},{x:1,st:6},{x:0,st:5}]){SV.breed='shiba';SV.job='gun2';SV.blv=42;SV.jlv=16;SV.cleared=7;SV.reb=0;SV.builds={gs:'ranged'};SV.stats={str:0,agi:32,vit:0,int:0,dex:48,luk:16};SV.tut=new Proxy({},{get:()=>1});SV.story=Object.fromEntries(STORY_ORDER.map(k=>[k,1]));SV.autoPick=true;jstAuto();for(const k of EQK){const sl=k==='acc2'?'acc':k;const it=genItem(2,k==='mouth'?4:2,{slot:sl,noSet:1,wt:'gun'});it.ref=k==='weapon'?3:0;SV.eq[k]=it}newRun(cfg.st,null,{heat:0,xmas:cfg.x});G.p.inv=1e9;H={n:0,d:0,mx:0,k:0,k1:0};const hp=[];for(let i=0;i<60*200;i++){if(state!=='play'){if(['level','chest','pick','shrine','tip'].includes(state)){state='play';show(null)}else break}update(1/60);if(i===60*60||i===60*180){const E=G.E.filter(e=>!e.dead&&!e.boss&&!e.elite);hp.push(E.length?Math.round(E.reduce((a,e)=>a+e.max,0)/E.length):0)}}out.push({cfg,xm:G.xmasRun,gap:G.mul.gapRaw,dmgM:+G.st.dmg.toFixed(2),cd:+G.st.cd.toFixed(2),cr:+(G.st.crit||0).toFixed(2),hp,hitAvg:Math.round(H.d/H.n),hitMax:Math.round(H.mx),kills:H.k,oneHit:+(H.k1/H.k).toFixed(2),kpm:Math.round(G.kills/(G.t/60))});end(false);state='hub'}JSON.stringify(out)`)")
        print(r,errs);await b.close()
asyncio.run(main())
