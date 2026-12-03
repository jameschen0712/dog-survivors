# 產生 gi.js（技能圖示）。圖示來源：game-icons.net（CC BY 3.0，作者 Lorc、Delapouite 等）
# 用法：npm i @iconify-json/game-icons（任意目錄），python3 tools/gi_build.py <icons.json 路徑>
import json,re,sys
src=open('index.html',encoding='utf-8').read()
names=set(re.findall(r"\['([a-z0-9-]+)','",src[src.index('const SKR='):src.index('const SKX=')]))
names|=set(re.findall(r"\['([a-z0-9-]+)','",src[src.index('const SKI_ID='):src.index('const SKI_ID=')+300]))
names|=set(re.findall(r':"([a-z0-9-]+)"',src[src.index('const PSI='):src.index('const KICO=')]))
names|=set(re.findall(r":'([a-z0-9-]+)'",src[src.index('const ULTI='):src.index('const LULT_K=')]))
ic=json.load(open(sys.argv[1]));al=ic.get('aliases',{})
def body(n):
    o=ic['icons'].get(n) or ic['icons'][al[n]['parent']]
    b=o['body'].replace(' fill="currentColor"','')
    return b
out={n:body(n) for n in sorted(names)}
js='/* 技能圖示：game-icons.net（CC BY 3.0）https://game-icons.net */\nwindow.GIB='+json.dumps(out,separators=(',',':'))+';\n'
open('gi.js','w',encoding='utf-8').write(js);print(len(out),len(js))
