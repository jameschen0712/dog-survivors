const fs=require('fs');let code=fs.readFileSync('/tmp/main.js','utf8');
code=code.replace('e.hp-=d;','globalThis.DMG=(globalThis.DMG||0)+Math.min(d,Math.max(0,e.hp));e.hp-=d;');
code=code.replace(/requestAnimationFrame\(loop\);\s*\}\s*$/,'requestAnimationFrame(loop);globalThis.gg=()=>({G,state,SV});Object.assign(globalThis,{JM,BUILDS,buildName,save,JOBS,update,statAuto,newRun,calcStats,choose,openLevel,rollChoices,choiceScore,applyChoice,TIERN,STAGES});}');
const noop=()=>{};const grad=()=>({addColorStop:noop});
const ctxP=new Proxy({},{get:(t,k)=>k==='measureText'?(()=>({width:50})):k==='createLinearGradient'||k==='createRadialGradient'?grad:(k in t?t[k]:noop),set:(t,k,v)=>{t[k]=v;return true}});
const els={};function el(id){if(els[id])return els[id];const o={id,listeners:{},classList:{toggle:noop,add:noop,remove:noop,contains:()=>false},style:{setProperty:noop},dataset:{},textContent:'',innerHTML:'',value:'',firstElementChild:{style:{}},width:88,height:88,addEventListener(t,f){(o.listeners[t]=o.listeners[t]||[]).push(f)},getContext:()=>ctxP,getBoundingClientRect:()=>({width:900,height:560,left:0,top:0}),setAttribute:noop,focus:noop,setPointerCapture:noop,scrollIntoView:noop,querySelectorAll:()=>[],querySelector:()=>null,insertAdjacentHTML:noop};return els[id]=o}
const store={};global.document={body:el('body'),getElementById:el,createElement:()=>el('c'+Math.random()),querySelectorAll:()=>[],addEventListener:noop,hidden:false};
global.location={hostname:'localhost',hash:'',pathname:'/',search:''};global.history={replaceState(){}};
global.window=global;global.devicePixelRatio=1;global.localStorage={getItem:k=>store[k]||null,setItem:(k,v)=>{store[k]=v},removeItem:k=>{delete store[k]}};
global.ResizeObserver=class{observe(){}};let raf;global.requestAnimationFrame=f=>{if(f.name!=="ovaLoop")raf=f;return 0};global.cancelAnimationFrame=()=>{};const winL={};global.addEventListener=(t,f)=>{(winL[t]=winL[t]||[]).push(f)};let T=0;global.performance={now:()=>T};
eval(code);
const tip=()=>{try{el('tipOk').listeners.click[0]()}catch(e){}};
el('breeds').listeners.click[0]({target:{closest:()=>({dataset:{b:'shiba'}})}});tip();try{el('newsClose').listeners.click[0]()}catch(e){}
const S=gg().SV;S.autoPick=true;S.tut={run:1,town2:1,card:1,job:1,tal:1,storyNew:1,nameAsk:1};S.name='測試';S.story={pro:1,intro:1,s0a:1,s1a:1,s2a:1,s3a:1,s4a:1,s0b:1,s1b:1,s2b:1,s3b:1,s4b:1};S.newsSeen='x';
const TIERCFG=[[8,0],[25,1],[45,2],[65,3],[85,4]];
const secs=+(process.argv[3]||150),reps=+(process.argv[4]||2);
const jobs=process.argv[2]==='all'?JOBS.map(r=>r[0]):process.argv[2].split(',');
for(const job of jobs){const t=JM[job].tier,[blv,stage]=TIERCFG[t];let dm=0,k=0,dmB=0;
 for(let r=0;r<reps;r++){S.job=job;S.blv=blv;S.jlv=1;S.stats={};S.tal={};S.builds={};statAuto();globalThis.DMG=0;
  newRun(stage);const G=gg().G;G.bossT=1e9;G.mul.hp*=+(process.env.HPM||12);let bd=0;
  for(let f=0;f<30*secs;f++){G.p.hp=G.p.max;const st=gg().state;if(st!=='play'){if(st==='chest'){try{el('chestOk').disabled=false;el('chestOk').listeners.click[0]()}catch(e){}}else if(st==='shrine'){el('shrineB').listeners.click[0]({target:{closest:()=>({dataset:{sh:'0'}})}})}else if(st==='level'){while(G.pend>0){applyChoice(rollChoices().sort((a,b)=>choiceScore(b)-choiceScore(a))[0]);G.pend--}globalThis.eval;}else{tip()}
    // force back to play
    try{if(gg().state!=='play'){el('resume').listeners.click[0]()}}catch(e){}continue}
   update(1/30)}
  dm+=globalThis.DMG;k+=G.kills}
 console.log([TIERN[t],JM[job].n.padEnd(7,'　'),'dmg',Math.round(dm/reps/1000)+'k','kills',Math.round(k/reps),'dps',Math.round(dm/reps/secs)].join(' '))}
