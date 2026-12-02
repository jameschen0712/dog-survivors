import asyncio,sys
from playwright.async_api import async_playwright
SRC=open('/home/claude/sprout-survivors/index.html').read().replace("let againGo=null;","let againGo=null;window.__E=s=>eval(s);",1)
SETUP=sys.argv[1]; STEPS=sys.argv[2:]
async def main():
    async with async_playwright() as p:
        b=await p.chromium.launch(executable_path='/usr/bin/google-chrome',args=['--no-sandbox'])
        ctx=await b.new_context(viewport={'width':390,'height':844},is_mobile=True,has_touch=True,device_scale_factor=2)
        pg=await ctx.new_page()
        async def h(route):
            u=route.request.url
            if 'supabase.co' in u or 'google' in u or '.mp3' in u: return await route.abort()
            if u.split('?')[0].rstrip('/').endswith(':8123'): return await route.fulfill(body=SRC,content_type='text/html')
            await route.continue_()
        await pg.route('**/*',h);errs=[];pg.on('pageerror',lambda e:errs.append(str(e)))
        await pg.goto('http://localhost:8123/?nolang');await pg.wait_for_timeout(800)
        await pg.evaluate("__E(`SV.breed='shiba';SV.name='小柴';SV.guideOff=1;SV.login={d:new Date().toDateString(),s:1,c:1};SV.tut=new Proxy({},{get:()=>1});SV.story=Object.fromEntries(STORY_ORDER.map(k=>[k,1]));"+SETUP+";save();goTown();setTimeout(()=>{document.querySelectorAll('.ov').forEach(o=>o.classList.add('hide'))},300)`)")
        await pg.wait_for_timeout(1200)
        for i,st in enumerate(STEPS):
            if st.startswith('wait'): await pg.wait_for_timeout(int(st[4:]));continue
            if st.startswith('shot'): await pg.screenshot(path=f'/tmp/pt/m_{st[4:]}.png');continue
            r=await pg.evaluate("__E(`"+st+"`)");print("R",r) if r is not None else None;await pg.wait_for_timeout(300)
        print('errs',errs[:3]);await b.close()
asyncio.run(main())
