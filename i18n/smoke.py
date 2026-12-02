import asyncio,sys
from playwright.async_api import async_playwright
SRC=open(sys.argv[1]).read().replace("let againGo=null;","let againGo=null;window.__E=s=>eval(s);",1)
TAG=sys.argv[2] if len(sys.argv)>2 else 'x'
W,H=(390,844) if (len(sys.argv)<=3 or sys.argv[3]!='desk') else (1280,800)
async def main():
    async with async_playwright() as p:
        b=await p.chromium.launch(executable_path='/usr/bin/google-chrome',args=['--no-sandbox'])
        mob=W<500
        pg=await (await b.new_context(viewport={'width':W,'height':H},is_mobile=mob,has_touch=mob,device_scale_factor=2 if mob else 1)).new_page()
        async def h(route):
            u=route.request.url
            if 'supabase.co' in u or '.mp3' in u: return await route.abort()
            if u.split('?')[0].rstrip('/').endswith(':8123'): return await route.fulfill(body=SRC,content_type='text/html')
            await route.continue_()
        await pg.route('**/*',h);errs=[];pg.on('pageerror',lambda e:errs.append(str(e)[:300]))
        await pg.goto('http://localhost:8123/?nolang');await pg.wait_for_timeout(1200)
        await pg.screenshot(path=f'/tmp/i18n_{TAG}_0first.png')
        await pg.evaluate("__E(`SV.breed='shiba';SV.name='Shiba';SV.guideOff=1;SV.login={d:new Date().toDateString(),s:1,c:1};SV.tut=new Proxy({},{get:()=>1});SV.story=Object.fromEntries(STORY_ORDER.map(k=>[k,1]));SV.blv=40;SV.cleared=3;SV.job='knight';SV.jlv=20;save();goTown();setTimeout(()=>{document.querySelectorAll('.ov').forEach(o=>o.classList.add('hide'))},300)`)")
        await pg.wait_for_timeout(900);await pg.screenshot(path=f'/tmp/i18n_{TAG}_1town.png')
        for tw in ['go','char','quest','col','soc','foot']:
            try:
                await pg.evaluate(f"__E(`const b=document.querySelector('[data-tw=\"{tw}\"]');b&&b.click()`)");await pg.wait_for_timeout(500)
                await pg.screenshot(path=f'/tmp/i18n_{TAG}_2{tw}.png')
            except Exception as e: errs.append('tab '+tw+' '+str(e)[:100])
        r=await pg.evaluate("""__E(`document.querySelectorAll('.ov').forEach(o=>o.classList.add('hide'));newRun(2,null,{heat:0});G.p.inv=1e9;let err=null;try{for(let i=0;i<60*130;i++){if(state!=='play'){if(['level','chest','pick','shrine','tip'].includes(state)){state='play';show(null)}else break}update(1/60);if(i%120===0)render()}}catch(e){err=String(e.stack).slice(0,300)}render();[state,Math.round(G.t),err]`)""")
        await pg.screenshot(path=f'/tmp/i18n_{TAG}_3run.png')
        r2=await pg.evaluate("""__E(`let err=null;try{for(let i=0;i<60*150;i++){if(state!=='play'){if(['level','chest','pick','shrine','tip'].includes(state)){state='play';show(null)}else break}update(1/60);if(i%120===0)render()}}catch(e){err=String(e.stack).slice(0,300)}render();[state,Math.round(G?G.t:0),err]`)""")
        await pg.screenshot(path=f'/tmp/i18n_{TAG}_4end.png')
        print(TAG,r,r2,'errs',errs[:6]);await b.close()
asyncio.run(main())
