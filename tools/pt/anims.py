import subprocess
from PIL import Image, ImageDraw
ts = "slash slash2 lunge stomp raise summon cross heal aimup howl spin cast breath trap whistle combo asura flurry throw lob fling knife gun bow".split()
LN = {'slash': 'sw', 'cast': 'mg', 'aimup': 'ar'}
steps = ["newRun(0);G.p.inv=1e9", "wait1500", "G.E.length=0;state='pause';show(null)"]
for t in ts:
    steps += [f"G.E.length=0;G.p.anim={{ty:'{t}',t:0.45*.3,d:.3,pr:1,a:0.3,c:'#ffb347',ln:'{LN.get(t, 'nov')}'}}", "wait120", f"shot_{t}"]
r = subprocess.run(['python3', '/tmp/pt/mob.py', "SV.cleared=3;SV.blv=30"] + steps, capture_output=True, text=True, cwd='/tmp/pt')
print(r.stdout[-300:], r.stderr[-500:])
W = H = 260; cols = 6; rows = (len(ts) + cols - 1) // cols
o = Image.new('RGB', (W * cols, H * rows), 'white'); d = ImageDraw.Draw(o)
for i, t in enumerate(ts):
    im = Image.open(f'/tmp/pt/m__{t}.png'); cx, cy = im.width // 2, im.height // 2
    o.paste(im.crop((cx - W // 2, cy - H // 2 - 20, cx + W // 2, cy + H // 2 - 20)), ((i % cols) * W, (i // cols) * H))
    d.text(((i % cols) * W + 5, (i // cols) * H + 5), t, fill='yellow')
o.save('/tmp/pt/anims.png')
