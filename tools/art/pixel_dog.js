/* 手繪像素狗狗：18×17 格模板，依犬種換耳朵／尾巴／花紋，兩格走路動畫 */
const PXT={
 headUp:[
  '.......KK....KK...',
  '......KPOK..KOPK..',
  '......KPOOKKOOPK..',
  '.....KOOOOOOOOOOK.',
  '.....KOOOOOOOOOOK.',
  '.....KOOESOOOESOK.',
  '.....KOOEEOOOEEOK.',
  '.....KOBWWWWWWWBK.',
  '.....KOOWWWNNWWOK.',
  '......KOWWWWWWWK..',
  '.......KRRRRRRK...'],
 headFlop:[
  '..................',
  '..................',
  '.......KKKKKKKK...',
  '.....KKOOOOOOOOKK.',
  '....KDDOOOOOOOODDK',
  '....KDDOESOOOESODDK'.slice(0,18),
  '....KDDOEEOOOEEODDK'.slice(0,18),
  '....KDDBWWWWWWWBDDK'.slice(0,18),
  '.....KDOWWWNNWWODK',
  '......KOWWWWWWWK..',
  '.......KRRRRRRK...'],
 body:[
  '..KOOOOOWWWWOK....',
  '..KOOOOOWWWWOK....',
  '..KOOOOOOOOOOK....',
  '...KKKKKKKKKK.....'],
 legs:[['...KOK....KOK.....','...KWK....KWK.....','...KK.....KK......'],
       ['..KOK......KOK....','..KWK......KWK....','..KK.......KK.....']],
 tails:{curl:[[0,8,'.KK.'],[0,9,'KOOK'],[0,10,'KOK.']],straight:[[0,7,'K...'],[0,8,'KK..'],[1,9,'KOK.'],[2,10,'K.']],none:[]}
};
function pxDogSprite(skid,fr){const k=skid+'|'+fr;if(!pxDogSprite.C)pxDogSprite.C=new Map();let cv=pxDogSprite.C.get(k);if(cv)return cv;
  const sk=SKM[skid]||SKM.shiba0,[,ear,,tail]=B[sk.b],f=sk.f,col={B:'#ff8fa3',E:lum(f)<.22?'#f4f0e8':'#2a1a10',K:lum(f)<.22?'#000':'#2a1a10',O:f,D:shade(f,-.28),W:lum(sk.f2)>lum(f)+.05?sk.f2:shade(f,.55),P:'#ff9fb0',R:'#e23a4e',S:'#fff',N:'#2a1a10'};
  const P=sk.pat,pc=sk.f2;cv=document.createElement('canvas');cv.width=18;cv.height=18;const c=cv.getContext('2d');
  const put=(rows,ox,oy)=>rows.forEach((r,y)=>[...r].forEach((ch,x)=>{if(ch!=='.'&&col[ch]){c.fillStyle=col[ch];c.fillRect(ox+x,oy+y,1,1)}}));
  const up=ear==='up'||ear==='bat';
  const tl=PXT.tails[tail==='none'?'none':(tail==='curl'||tail==='pom')?'curl':'straight'];put(PXT.body,0,11);tl.forEach(([x,y,r])=>put([r],x,y+(fr&&tail!=='none'?-1:0)));put(PXT.legs[fr],0,15);
  put(up?PXT.headUp:PXT.headFlop,0,0);
  // 花紋
  c.fillStyle=pc;if(P==='spots'||P==='merle'){for(const [x,y] of [[4,12],[7,13],[10,13],[8,3],[14,4]])c.fillRect(x,y,1,1)}else if(P==='patch'||P==='tri'||P==='saddle'){c.fillRect(4,11,3,2)}else if(P==='mask'){c.fillRect(9,8,4,1)}
  pxDogSprite.C.set(k,cv);return cv}
