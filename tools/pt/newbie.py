import asyncio, json
from playwright.async_api import async_playwright
SRC = open('/home/claude/sprout-survivors/index.html').read().replace("let againGo=null;", "let againGo=null;window.__E=s=>eval(s);", 1)
HOOK = r"""
window.LOG=[];const T0=performance.now();const tm=()=>((performance.now()-T0)/1000).toFixed(1);
const wrap=(n)=>{const f=window.__E(n);window.__E(n+'=function(...a){LOG.push([tm(),"'+n+'",String(a[1]||a[0]||"").slice(0,40),String(a[2]||a[1]||"").replace(/<[^>]+>/g,"").length]);return f0.apply(this,a)}'.replace('f0','window.__F_'+n));window['__F_'+n]=f};
"""
async def main():
    async with async_playwright() as p:
        b = await p.chromium.launch(executable_path='/usr/bin/google-chrome', args=['--no-sandbox'])
        ctx = await b.new_context(viewport={'width': 390, 'height': 844}, is_mobile=True, has_touch=True, device_scale_factor=2)
        pg = await ctx.new_page()
        async def h(route):
            u = route.request.url
            if 'supabase.co' in u or 'google' in u or '.mp3' in u: return await route.abort()
            if u.split('?')[0].rstrip('/').endswith(':8123'): return await route.fulfill(body=SRC, content_type='text/html')
            await route.continue_()
        await pg.route('**/*', h); errs = []; pg.on('pageerror', lambda e: errs.append(str(e)))
        await pg.goto('http://localhost:8123/?nolang'); await pg.wait_for_timeout(1500)
        # hook common popups
        await pg.evaluate("""__E(`window.LOG=[];window.T0=performance.now();
          for(const n of ['showTip','ask','playStory','banner','openLogin','openNews','openName','openBreeds']){const f=eval(n);if(typeof f!=='function')continue;
            const w=function(...a){LOG.push([((performance.now()-T0)/1000).toFixed(1),n,String(a[1]===undefined?a[0]:a[1]).slice(0,50),String(a[2]||a[0]||'').replace(/<[^>]+>/g,'').length]);return f.apply(this,a)};
            try{eval(n+'=w')}catch(e){window[n]=w}}`)""")
        shots = []
        async def shot(tag):
            await pg.screenshot(path=f'/tmp/pt/nb_{tag}.png'); shots.append(tag)
        await shot('00_start')
        # step through: click any visible primary button repeatedly, recording
        for step in range(40):
            info = await pg.evaluate("""__E(`(()=>{const vis=[...document.querySelectorAll('.ov')].filter(o=>!o.classList.contains('hide')).map(o=>o.id);return JSON.stringify({state,vis,breed:SV.breed||null,runs:SV.runs||0})})()`)""")
            d = json.loads(info)
            await shot(f'{step:02d}_{d["state"]}_{"-".join(d["vis"])[:30]}')
            if d['state'] == 'play' and not d['vis']:
                break
            # choose something sensible
            clicked = await pg.evaluate("""__E(`(()=>{const ov=[...document.querySelectorAll('.ov')].filter(o=>!o.classList.contains('hide')&&o.id!=='pullov').pop();const root=ov||document.body;
               const bs=[...root.querySelectorAll('button:not([disabled])')].filter(b=>b.offsetParent);if(document.getElementById('nameRnd')&&document.getElementById('nameRnd').offsetParent)document.getElementById('nameRnd').click();const pref=bs.find(b=>b.id==='nameOk')||bs.find(b=>/跳過/.test(b.textContent))||bs.find(b=>/開始|出發|確定|好|知道了|下一步|繼續|選這|就是|進入|出戰|決定|OK/.test(b.textContent))||bs.find(b=>!/抽/.test(b.textContent));if(pref){const t=pref.textContent.trim().slice(0,20);pref.click();return t}return null})()`)""")
            print('step', step, d, '->', clicked)
            await pg.wait_for_timeout(900)
        # play the first run with autopick for 150s simulated
        await pg.evaluate("__E(`SV.autoPick=true`)")
        for i in range(6):
            await pg.wait_for_timeout(5000)
            st = await pg.evaluate("__E(`state+' t='+(G&&G.t|0)+' lv='+(G&&G.lvl)`)")
            print('run', st)
            await shot(f'run_{i}')
            await pg.evaluate("""__E(`if(['level','chest','pick','shrine','tip'].includes(state)){const b=[...document.querySelectorAll('.ov:not(.hide) button')].find(x=>x.offsetParent);b&&b.click()}`)""")
        log = await pg.evaluate("__E(`JSON.stringify(LOG)`)")
        print('LOG', log)
        print('errs', errs[:3])
        await b.close()
asyncio.run(main())
