// 從 Lv1 開新角色一路玩：自動選關、換裝、配點、天賦、轉職、精煉、升階
const fs=require('fs');let code=fs.readFileSync(process.env.SRC||'/tmp/main.js','utf8');
code=code.replace(/requestAnimationFrame\(loop\);\s*\}\s*$/,'requestAnimationFrame(loop);globalThis.gg=()=>({G,state,SV,joy});globalThis.__ev=s=>eval(s);Object.assign(globalThis,{choosePick:typeof choosePick!=="undefined"?choosePick:()=>{},dash,update,rollChoices,choiceScore,applyChoice});}');
const pre=fs.readFileSync('/tmp/jobsim.js','utf8');const head=pre.slice(pre.indexOf('const noop'),pre.indexOf('eval(code);'));eval(head);eval(code);
const tip=()=>{try{el('tipOk').listeners.click[0]()}catch(e){}};
el('breeds').listeners.click[0]({target:{closest:()=>({dataset:{b:'shiba'}})}});tip();try{el('newsClose').listeners.click[0]()}catch(e){}
const S=gg().SV;S.autoPick=true;S.tut=new Proxy({},{get:()=>1});S.name='t';S.story=new Proxy({},{get:()=>1});S.newsSeen='x';
const LINE=process.env.LINE||'sw',N=+(process.env.RUNS||60),TAG=process.env.TAG||'c';const log=[];const t0=Date.now();
const out=f=>fs.writeFileSync(`/tmp/career_${TAG}.json`,JSON.stringify(log));
const E=s=>globalThis.__ev(s);
function prep(){E(`
 if(canJob()){const ks=kids(SV.job).filter(k=>JM[k].line==='${LINE}'||JM[SV.job].line!=='nov'||true);const lk=ks.filter(k=>JM[k].line==='${LINE}');const ki=[${process.env.KIDS||'0'}][(SV.__jc||[]).length]||0;const pick=lk[Math.min(ki,lk.length-1)]||ks[0];stashTier();SV.job=pick;SV.jlv=1;SV.jxp=0;SV.maxTier=Math.max(SV.maxTier||0,JM[pick].tier);SV.__jc=(SV.__jc||[]);SV.__jc.push([SV.runs,pick,SV.blv])}
 SV.stats=SV.stats||{};SV.tal=SV.tal||{};statAuto();jstAuto();
 autoEquip();
 const M=m2();for(const k of EQK){const it=SV.eq[k];if(!it)continue;let g=0;while(it&&it.ref<6&&M.ore>=refOre(it)&&SV.zeny>=refCost(it)&&g++<6){SV.zeny-=refCost(it);M.ore-=refOre(it);if(Math.random()<REF_P[it.ref+1])it.ref++;else it.ref=Math.max(0,it.ref-1)}}
 if(SV.inv.length>100){SV.inv.sort((a,b)=>itemScore(a)-itemScore(b));SV.inv.splice(0,40)}
`)}
function pickStage(){return E(`(()=>{const mx=Math.max(SV.stage||0,Math.min(STAGES.length-1,SV.cleared||0));let s=0;for(let i=0;i<=mx;i++)if(STAGES[i].rec<=SV.blv+4)s=i;let h=0;if(s===6&&(SV.cleared||0)>=7&&SV.blv>=88){h=Math.min(10,((SV.heat||{})[6]||0)+1)}return [s,h]})()`)}
function playRun(stage,heat,xm){E(xm==='wb'?`SV.wbDay='';wbStart();if(${process.env.INV?1:0})G.p.inv=1e9`:xm?`newRun(${stage},null,{heat:0,xmas:1})`:`newRun(${stage},null,{heat:${heat||0}})`);let G=gg().G,J=gg().joy;let f=0;
  while(f++<30*600){const st=gg().state;if(st==='over')break;G=gg().G;if(!G)break;
    if(st!=='play'){if(st==='chest'){try{el('chestOk').disabled=false;el('chestOk').listeners.click[0]()}catch(e){}}else if(st==='shrine'){try{el('shrineB').listeners.click[0]({target:{closest:()=>({dataset:{sh:'0'}})}})}catch(e){}}else if(st==='pick'){choosePick(0)}else if(st==='level'){while(G.pend>0){applyChoice(rollChoices().sort((a,b)=>choiceScore(b)-choiceScore(a))[0]);G.pend--}}else tip();try{if(gg().state!=='play'&&gg().state!=='over')el('resume').listeners.click[0]()}catch(e){}if(!['play','over'].includes(gg().state)){E(`state='play';show(null)`)}continue}
    const p=G.p,keep=55,low=p.hp<p.max*.4;let fx=0,fy=0,danger=0;
    for(const e of G.E){if(e.dead||e.flee||e.under)continue;const dx=p.x-e.x,dy=p.y-e.y,d=Math.hypot(dx,dy)+1,rr=e.r+p.r;const want=e.boss?150:(low?220:keep);if(d<want){const w=(want-d)/want*(e.boss?3:1)*(d<rr+12?4:1);fx+=dx/d*w;fy+=dy/d*w}if(d<rr+20)danger++}
    for(const b of G.B||[]){const px=b.x+(b.vx||0)*.35,py=b.y+(b.vy||0)*.35,dx=p.x-px,dy=p.y-py,d=Math.hypot(dx,dy)+1;if(d<70){const w=(70-d)/70*3;fx+=dx/d*w;fy+=dy/d*w;if(d<30)danger+=2}}
    for(const z of G.Z){if(z.k!=='bz')continue;const dx=p.x-z.x,dy=p.y-z.y,d=Math.hypot(dx,dy)+1;if(d<z.R+25){const w=4*(z.R+25-d)/(z.R+25)+1;fx+=dx/d*w;fy+=dy/d*w;danger+=2}}
    let m=Math.hypot(fx,fy);
    if(m<.15){let best=null,bd=1e9;for(const g of G.J){if(g.m)continue;const d=Math.hypot(g.x-p.x,g.y-p.y);if(d<bd){bd=d;best=g}}if(best&&bd<400){fx=best.x-p.x;fy=best.y-p.y}else{let ne=null,nd=1e9;for(const e of G.E){if(e.dead)continue;const d=Math.hypot(e.x-p.x,e.y-p.y);if(d<nd){nd=d;ne=e}}if(ne&&nd>75){fx=ne.x-p.x;fy=ne.y-p.y}}m=Math.hypot(fx,fy)}
    if(m>0){J.on=true;J.x=fx/m;J.y=fy/m}else J.on=false;if(danger>=3&&!(G.dashCd>0))try{dash()}catch(e){}
    try{update(1/30)}catch(e){log.push({err:String(e&&e.stack||e).slice(0,300)});out();E(`end(false)`);break}}
  if(gg().state!=='over'){try{E(`if(G&&state!=='over')end(false)`)}catch(e){}}
  const r=E(`(()=>{const g=G;const res={wb:Math.round(g.wbDmg||0),full:!!g.wbFull,lvl:g.lvl,xm:!!g.xmasRun,bt:g.xsg?g.xsg.bt:'',xsk:(g.E||[]).filter(e=>/^x(ginger|sock|candy|snow|gift|nut)$/.test(e.type)).length,oth:(g.E||[]).filter(e=>!/^x/.test(e.type)&&!e.boss).length,t:Math.round(g.t),win:!!g.bossDone&&!g.escaped&&g.p.hp>0,kills:g.kills,lv:g.lvl,boss:!!g.bossDone,lh:g.lastHit,xb:(g.rw&&g.rw.xbell)||0,xs:!!g.xs_xsanta,xk:!!g.xs_xknight,ds:g.xd_xsanta,dk:g.xd_xknight,mh:g.minHp===undefined?1:+g.minHp.toFixed(2),bm:g.bossMin===undefined?1:+g.bossMin.toFixed(2),nh:!(g.dmgN>0),bhp:g.boss?Math.round(g.boss.hp/g.boss.max*100):-1};if(g.bossPick)try{takeBossPick(0)}catch(e){}return res})()`);
  try{E(`G=null;state='hub'`)}catch(e){}return r}

const CFG=JSON.parse(process.env.CFG||'[]');const res=[];
for(const c of CFG){
  E(`SV.blv=${c.blv};SV.job='${c.job}';SV.jlv=${c.jlv};SV.bxp=0;SV.stats={};SV.cleared=7;SV.stage=6;SV.reb=0;statAuto();jstAuto();SV.inv=[];
   for(const k of EQK){const sl=(k==='acc2')?'acc':k;const it=genItem(${c.st},0,{slot:sl,noSet:1,wt:'${c.wt||'gs'}'});it.rar=${c.rar};const r0=0;it.main=Math.round(it.main*RAR[${c.rar}].m/RAR[it.rar>=0?0:0].m/ (1));SV.eq[k]=null;
     const g2=genItem(${c.st},${c.rar},{slot:sl,noSet:1,wt:'${c.wt||'gs'}'});g2.ref=${c.ref};g2.star=${c.star};SV.eq[k]=g2}`);
  const pw=E(`[Math.round(powerOf()),+calcStats().dmg.toFixed(2),Math.round(calcStats().hp)]`);
  let w=0,tt=0,mh=0,n=+(c.n||6),bt=0;
  const wbs=[];for(let r=0;r<n;r++){const x=playRun(c.stage,0,c.wb?'wb':!!c.xm);if(x.win)w++;tt+=x.t;mh+=x.mh;wbs.push([x.wb,x.t,x.lvl,x.lh])}
  res.push({...c,pw,win:w+'/'+n,t:Math.round(tt/n),wbs});console.log(JSON.stringify(res[res.length-1]));
}
process.exit(0);
