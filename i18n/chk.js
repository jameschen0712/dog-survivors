const c=process.argv[2],lg=process.argv[3]||'en';const a=require('./chunks/'+c+'.json'),b=require('./chunks/'+c+'.'+lg+'.json');console.log(c,a.length,b.length);
a.forEach((k,i)=>{const ph=(k.match(/\{\d+\}/g)||[]).sort().join(),pb=((b[i]||'').match(/\{\d+\}/g)||[]).sort().join();if(ph!==pb)console.log('PH',i,JSON.stringify(k).slice(0,80),'|',JSON.stringify(b[i]).slice(0,80));
 const t1=(k.match(/<[a-z]+/g)||[]).join(),t2=((b[i]||'').match(/<[a-z]+/g)||[]).join();if(t1!==t2)console.log('TAG',i,t1,'|',t2)});
