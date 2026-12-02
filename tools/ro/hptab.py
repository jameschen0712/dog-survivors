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
        r=await pg.evaluate("__E(`const J=['novice','sword','sword','knight','knight','lknight','lknight'],LV=[5,15,30,45,60,75,90];const out=[];const oh=hurt;let H={n:0,d:0};hurt=function(e,d,...a){if(!e.boss&&d>0){H.n++;H.d+=d}return oh.call(this,e,d,...a)};for(let st=0;st<7;st++){SV.breed='shiba';SV.job=J[st];SV.blv=LV[st];SV.jlv=30;SV.cleared=7;SV.stats={};SV.reb=0;SV.tut=new Proxy({},{get:()=>1});SV.story=Object.fromEntries(STORY_ORDER.map(k=>[k,1]));SV.autoPick=true;statAuto();jstAuto();for(const k of EQK){const sl=k==='acc2'?'acc':k;const it=genItem(st,2,{slot:sl,noSet:1,wt:'sw'});it.ref=4;SV.eq[k]=it}newRun(st,null,{heat:0});G.p.inv=1e9;H={n:0,d:0};const hp=[];let h1=null;for(let i=0;i<60*210;i++){if(state!=='play'){if(['level','chest','pick','shrine','tip'].includes(state)){state='play';show(null)}else break}update(1/60);if(i===60*60||i===60*200){const E=G.E.filter(e=>!e.dead&&!e.boss&&!e.elite);hp.push(E.length?Math.round(E.reduce((a,e)=>a+e.max,0)/E.length):0);if(i===60*60)h1=H.n?Math.round(H.d/H.n):0}}out.push({st,lv:LV[st],job:J[st],cd:+G.st.cd.toFixed(2),hp60:hp[0],hp200:hp[1],hit60:h1,hitAvg:H.n?Math.round(H.d/H.n):0,kpm:Math.round(G.kills/(G.t/60))});end(false);state='hub'}JSON.stringify(out)`)")
        print(r,errs);await b.close()
asyncio.run(main())
