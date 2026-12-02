// Merge chunks/cNN.json + cNN.<lang>.json (+ overrides/<lang>.json) into dict/<lang>.json
// usage: node merge.js en
const fs=require('fs'),path=require('path');
const lang=process.argv[2]||'en',dir=path.join(__dirname,'chunks');
const out={};
for(const f of fs.readdirSync(dir).filter(f=>/^c\d+\.json$/.test(f)).sort()){
  const a=require(path.join(dir,f)),bf=path.join(dir,f.replace('.json','.'+lang+'.json'));
  if(!fs.existsSync(bf)){console.log('missing',bf);continue}
  const b=require(bf);if(a.length!==b.length&&lang==='en')throw new Error(f+' length mismatch');
  a.forEach((k,i)=>{if(b[i]!==null&&b[i]!==undefined)out[k]=b[i]});
}
const of=path.join(__dirname,'overrides',lang+'.json');
if(fs.existsSync(of))Object.assign(out,JSON.parse(fs.readFileSync(of,'utf8')));
fs.mkdirSync(path.join(__dirname,'dict'),{recursive:true});
fs.writeFileSync(path.join(__dirname,'dict',lang+'.json'),JSON.stringify(out,null,0));
console.log(lang,Object.keys(out).length,'entries');
