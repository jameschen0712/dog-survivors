const fs=require('fs'),acorn=require('acorn');const CJK=/[㐀-鿿]/;
const html=fs.readFileSync(process.argv[2],'utf8');
const s=max=(a)=>a;const m=[...html.matchAll(/<script>([\s\S]*?)<\/script>/g)].map(x=>x[1]).sort((a,b)=>b.length-a.length)[0];
const ast=acorn.parse(m,{ecmaVersion:'latest'});const out={cmp:[],call:[],sw:[]};
function walk(n,p){if(!n||typeof n.type!=='string')return;
 if(n.type==='BinaryExpression'&&/^[!=]==?$/.test(n.operator)){for(const side of [n.left,n.right])if(side.type==='Literal'&&typeof side.value==='string'&&CJK.test(side.value))out.cmp.push(m.slice(n.start,n.end).slice(0,90))}
 if(n.type==='CallExpression'&&n.callee.type==='MemberExpression'&&n.callee.property&&/^(includes|indexOf|startsWith|endsWith|split|replace|replaceAll|match|test|search|lastIndexOf)$/.test(n.callee.property.name||'')){for(const a of n.arguments)if((a.type==='Literal'&&typeof a.value==='string'&&CJK.test(a.value))||(a.type==='Literal'&&a.regex&&CJK.test(a.regex.pattern)))out.call.push(m.slice(n.start,n.end).slice(0,110))}
 if(n.type==='SwitchCase'&&n.test&&n.test.type==='Literal'&&CJK.test(String(n.test.value)))out.sw.push(n.test.value);
 for(const k in n){if(k==='start'||k==='end')continue;const v=n[k];if(Array.isArray(v))v.forEach(c=>walk(c,n));else if(v&&typeof v.type==='string')walk(v,n)}}
walk(ast);console.log(JSON.stringify(out,null,1));
