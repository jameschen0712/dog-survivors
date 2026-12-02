/* ---------- 畫風：塗鴉（試做）——抖動粗黑線、顏色故意歪出線外、筆記本白底；線條每 0.14 秒微微重畫（手繪抖動感） ---------- */
const DOOD=()=>SV.art==='doodle',DOL='#222',DOODE={sprout:1,shroom:1,bat:1,beetle:1,golem:1};
let dSeed=1;const dRnd=()=>(dSeed=(dSeed*16807)%2147483647)/2147483647;
/* 抖動曲線：點列 → 平滑路徑（每點加一點亂數），畫兩次像筆描 */
function dPath(c,pts,close,j){c.beginPath();const P=pts.map(([x,y])=>[x+(dRnd()-.5)*j,y+(dRnd()-.5)*j]);if(close)P.push(P[0],P[1]);c.moveTo(P[0][0],P[0][1]);
  for(let i=1;i<P.length-1;i++){const mx=(P[i][0]+P[i+1][0])/2,my=(P[i][1]+P[i+1][1])/2;c.quadraticCurveTo(P[i][0],P[i][1],mx,my)}if(!close)c.lineTo(P[P.length-1][0],P[P.length-1][1])}
function dLine(c,pts,close,w,col,j){c.strokeStyle=col||DOL;c.lineCap='round';c.lineJoin='round';j=j===undefined?1.6:j;c.lineWidth=w;dPath(c,pts,close,j);c.stroke();c.lineWidth=w*.55;c.globalAlpha*=.8;dPath(c,pts,close,j*1.3);c.stroke();c.globalAlpha/=.8}
const dOv=(cx,cy,rx,ry,n,a0)=>Array.from({length:n||18},(_,i)=>{const a=(a0||0)+i/(n||18)*TAU;return[cx+Math.cos(a)*rx,cy+Math.sin(a)*ry]});
/* 上色：歪一點、淡一點，像蠟筆塗不準 */
function dFill(c,pts,col,ox,oy){c.save();c.globalAlpha*=.92;c.fillStyle=col;c.beginPath();pts.forEach(([x,y],i)=>i?c.lineTo(x+ox,y+oy):c.moveTo(x+ox,y+oy));c.closePath();c.fill();c.restore()}
function drawDogDoodle(c,skid,t,face,mv){const sk=SKM[skid]||SKM.shiba0,[,ear,sn,tail,sz0,o]=B[sk.b],sz=Math.sqrt(sz0),f=sk.f,fd=shade(f,-.22),cr=lum(sk.f2)>lum(f)+.05?sk.f2:shade(f,.6),P=sk.pat,pc=sk.f2;
  dSeed=1+Math.floor(t*7)%5*977;const w=2.4,step=mv?Math.sin(t*14):0,bob=mv?-Math.abs(step)*1.6:Math.sin(t*3)*.6;
  c.save();c.scale(face*sz*.62,sz*.62);c.fillStyle='rgba(0,0,0,.12)';c.beginPath();c.ellipse(0,31,24,5,0,0,TAU);c.fill();c.translate(0,bob);
  const ox=1.8,oy=1.4,hx=4,hy=-20;
  const head=dOv(hx,hy,21,18,20),body=dOv(-4,11,19,13,18);
  // 尾巴
  const tw=Math.sin(t*(mv?16:6))*3;
  if(tail==='curl'||tail==='pom'){const tp=dOv(-26,-2+tw*.3,tail==='pom'?8:6.5,tail==='pom'?8:6.5,12);dFill(c,tp,tail==='pom'?cr:f,ox,oy);dLine(c,tp,1,w)}
  else if(tail!=='none'){const tp=[[-20,6],[-30,-2+tw],[-34,-10+tw]];dLine(c,tp,0,tail==='fluff'?w*2.4:w*1.6,f,1);dLine(c,tp.map(([x,y])=>[x,y]),0,w*.9,DOL,1.2)}
  // 腿（四條短線＋小腳）
  for(const [lx,ph] of [[-16,0],[-8,Math.PI],[2,Math.PI],[9,0]]){const lift=mv?Math.max(0,Math.sin(t*14+ph))*3:0;dLine(c,[[lx,18],[lx+.5,27-lift]],0,w);dLine(c,[[lx-2.5,28-lift],[lx+3.5,28-lift]],0,w)}
  // 身體
  dFill(c,body,f,ox,oy);
  if(P==='spots'||P==='merle'){dSeed+=3;for(let i=0;i<5;i++)dFill(c,dOv(-16+dRnd()*24,5+dRnd()*12,2.4+dRnd()*2,2,8),pc,0,0)}
  else if(P==='patch'||P==='tri'||P==='saddle')dFill(c,dOv(-8,6,9,6,10),pc,0,0);
  dFill(c,dOv(0,15,9,5.5,12),cr,0,0);
  dLine(c,body,1,w);
  // 耳朵（尖耳先畫，頭蓋上去；垂耳最後畫在頭上）
  const up=ear==='up'||ear==='bat',big=ear==='bat'?1.3:1;
  const eL=[[hx-16,hy-8],[hx-14,hy-26*big],[hx-4,hy-16]],eR=[[hx+6,hy-17],[hx+15,hy-27*big],[hx+17,hy-7]];
  if(up){dFill(c,eL,f,ox,oy);dFill(c,eR,f,ox,oy);dLine(c,eL,0,w);dLine(c,eR,0,w)}
  // 頭
  dFill(c,head,f,ox,oy);
  if(P==='spots'||P==='merle'){for(let i=0;i<4;i++)dFill(c,dOv(hx-12+dRnd()*24,hy-12+dRnd()*14,2.2+dRnd()*1.6,1.8,8),pc,0,0)}
  else if(P==='patch'||P==='tri')dFill(c,dOv(hx-7,hy-3,7,6.5,10),pc,0,0);
  if(o&&o.husky)dFill(c,[[hx-2,hy-16],[hx+2,hy+2],[hx+6,hy-16]],cr,0,0);
  dFill(c,dOv(hx+3,hy+7,10,6.5,12),P==='mask'?pc:cr,0,0);
  dLine(c,head,1,w);
  if(!up){const L=ear==='long'?1.3:1;for(const s of [-1,1]){const e=dOv(hx+s*19,hy-4+(L-1)*6,5.5,11*L,12,s*.4);dFill(c,e,fd,ox,oy);dLine(c,e,1,w)}}
  // 臉：豆豆眼＋小亮點、鼻子、ω 嘴、腮紅
  const blink=Math.sin(t*.9+.3)>.975;
  for(const ex of [hx-6,hx+11]){if(blink)dLine(c,[[ex-3,hy-2],[ex+3,hy-2]],0,w*.9);else{c.fillStyle=DOL;c.beginPath();c.ellipse(ex,hy-3,2.7,3.5,0,0,TAU);c.fill();c.fillStyle='#fff';c.beginPath();c.arc(ex-.9,hy-4.4,1,0,TAU);c.fill()}}
  c.fillStyle=DOL;c.beginPath();c.ellipse(hx+3,hy+4.5,2.8,2,0,0,TAU);c.fill();
  dLine(c,[[hx-2,hy+8.5],[hx+.5,hy+10.5],[hx+3,hy+8.5],[hx+5.5,hy+10.5],[hx+8,hy+8.5]],0,w*.7,DOL,.6);
  c.fillStyle='rgba(255,90,120,.38)';c.beginPath();c.ellipse(hx-12,hy+5,3.8,2.2,0,0,TAU);c.ellipse(hx+17,hy+5,3.8,2.2,0,0,TAU);c.fill();
  // 項圈
  dLine(c,[[hx-12,hy+16],[hx+3,hy+19],[hx+16,hy+15]],0,w*1.3,'#e23a4e',.8);
  c.restore()}
function drawPlayerDoodle(p){ctx.save();ctx.translate(p.x,p.y+2);drawDogDoodle(ctx,G.skin,G.t,p.face,p.mv);ctx.restore()}
function enemySpriteDoodle(type,fr){const n=Math.ceil(EC_SZ*2*EC_RES),cv2=document.createElement('canvas');cv2.width=cv2.height=n;const c=cv2.getContext('2d');c.translate(n/2,n/2);c.scale(EC_RES,EC_RES);
  dSeed=31+Math.floor(fr/2)*131+type.length*7;const ph=fr/EC_FR*TAU,w=1.7,ox=1.3,oy=1;c.fillStyle='rgba(0,0,0,.12)';c.beginPath();c.ellipse(0,11,10,2.6,0,0,TAU);c.fill();
  const face=(y,mean)=>{for(const ex of [-4,4]){c.fillStyle=DOL;c.beginPath();c.ellipse(ex,y,1.7,2.3,0,0,TAU);c.fill()}if(mean){dLine(c,[[-7,y-4.5],[-2,y-3]],0,w*.8);dLine(c,[[2,y-3],[7,y-4.5]],0,w*.8)}};
  if(type==='sprout'){const b=dOv(0,3,11,9+Math.sin(ph)*.6,16);dFill(c,b,'#9ee07a',ox,oy);dLine(c,b,1,w);dLine(c,[[0,-6],[-6,-14],[-11,-10]],0,w);dLine(c,[[0,-6],[6,-15],[11,-11]],0,w);dFill(c,[[0,-6],[-6,-14],[-11,-10]],'#5fb04a',0,0);dFill(c,[[0,-6],[6,-15],[11,-11]],'#5fb04a',0,0);face(3,1)}
  else if(type==='shroom'){const cap=[[-13,-1],[-12,-9],[-5,-14],[5,-14],[12,-9],[13,-1]];dFill(c,cap,'#b79cff',ox,oy);dLine(c,cap,1,w);const st=[[-5,-1],[-5,10],[5,10],[5,-1]];dFill(c,st,'#fff6e6',ox*.5,oy*.5);dLine(c,st,0,w);
    for(const [a,b2,r] of [[-6,-7,2.2],[3,-10,2.6],[8,-4,1.6]])dLine(c,dOv(a,b2,r,r,8),1,w*.6);face(4)}
  else if(type==='bat'){const fl=Math.sin(ph*1.5)*3;for(const s of [-1,1]){const wg=[[s*5,-2],[s*12,-8-fl],[s*14,-3-fl],[s*18,-6-fl],[s*16,3],[s*7,3]];dFill(c,wg,'#8a7fd0',0,0);dLine(c,wg,1,w)}
    const b=dOv(0,0,7.5,7,14);dFill(c,b,'#a99cf0',ox,oy);dLine(c,b,1,w);dLine(c,[[-5,-5],[-4,-10],[-1,-6]],0,w);dLine(c,[[1,-6],[4,-10],[5,-5]],0,w);
    c.fillStyle='rgba(255,200,80,.45)';c.beginPath();c.arc(0,10,5,0,TAU);c.fill();dLine(c,dOv(0,10,3.2,3.2,8),1,w*.8,'#c67a10');face(-1)}
  else if(type==='beetle'){for(const s of [-1,1])for(const ly of [-2,4])dLine(c,[[s*7,ly],[s*12,ly+3]],0,w*.8);const b=dOv(0,1,10,8,16);dFill(c,b,'#5fae6a',ox,oy);dLine(c,b,1,w);dLine(c,[[0,-6],[0,9]],0,w*.7);dLine(c,[[8,-5],[13,-12],[15,-9]],0,w);face(-2,1)}
  else if(type==='golem'){const b=[[-11,8],[-12,-3],[-6,-10],[4,-11],[11,-4],[11,7],[3,10]];dFill(c,b,'#c4c0b0',ox,oy);dLine(c,b,1,w);dLine(c,[[-6,4],[-2,1],[0,5]],0,w*.6);dLine(c,[[5,-6],[7,-2]],0,w*.6);face(-1,1)}
  return cv2}
let tilesDood=null;
function makeTileDoodle(){const cv2=document.createElement('canvas');cv2.width=cv2.height=256;const c=cv2.getContext('2d');dSeed=4242;
  c.fillStyle='#fbfaf4';c.fillRect(0,0,256,256);c.strokeStyle='rgba(120,170,230,.32)';c.lineWidth=1.2;for(let y=16;y<256;y+=32){c.beginPath();c.moveTo(0,y);c.lineTo(256,y);c.stroke()}
  const wrap=f=>{for(const ox of [-256,0,256])for(const oy of [-256,0,256]){c.save();c.translate(ox,oy);f();c.restore()}};
  for(let i=0;i<22;i++){const x=dRnd()*256,y=dRnd()*256,s=dSeed;wrap(()=>{dSeed=s;c.globalAlpha=.55;dLine(c,[[x-3,y],[x-5,y-7]],0,1.4,'#5aa24a',.8);dLine(c,[[x,y],[x,y-9]],0,1.4,'#5aa24a',.8);dLine(c,[[x+3,y],[x+5,y-6]],0,1.4,'#5aa24a',.8);c.globalAlpha=1})}
  for(let i=0;i<6;i++){const x=dRnd()*256,y=dRnd()*256,s=dSeed,col=['#ff7a9a','#ffc93c','#8f7cff'][i%3];wrap(()=>{dSeed=s;c.globalAlpha=.6;for(let k=0;k<5;k++){const a=k/5*TAU;dLine(c,dOv(x+Math.cos(a)*3.4,y+Math.sin(a)*3.4,2.2,2.2,6),1,1.1,col,.5)}c.globalAlpha=1})}
  return cv2}
