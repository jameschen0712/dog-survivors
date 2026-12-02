const fs=require('fs');const L=fs.readFileSync(process.argv[2],'utf8').split('\n');
const NEWS=L.filter(l=>/^ \{v:'/.test(l)).map(l=>eval('('+l.trim().replace(/,?\];?$/,'').replace(/,$/,'')+')'));
let o='# 汪汪倖存者 更新紀錄\n';
for(const n of NEWS){o+=`\n## V${n.v}（${n.d}）${n.t}\n\n`+n.items.map(([k,t])=>`- **${k}** ${t}`).join('\n')+'\n'}
fs.writeFileSync(process.argv[3],o);console.log(NEWS.length);
