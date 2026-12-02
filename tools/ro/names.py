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
        r=await pg.evaluate("""__E(`SV.breed='shiba';SV.job='knight';let bad=[],n=0;for(let st=0;st<7;st++)for(let k=0;k<300;k++){const it=genItem(st,k%5);n++;const a=it.n;const c=itemNameOf(it);if(c!==a)bad.push([a,c])}for(let st=0;st<7;st++){const u=genUnique(st);if(itemNameOf(u)!==u.n)bad.push([u.n,itemNameOf(u)])}[n,bad.length,bad.slice(0,8),location.href]`)""")
        print(r,errs);await b.close()
asyncio.run(main())
