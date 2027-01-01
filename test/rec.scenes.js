W.h=10;W.m=8;W.timer=1000;
function run(name,script){ W.exited=false;W.asked=[];W.buzz=[];W.timers=[];W.store={};W.timer=1000; $G.Tools.timer=null;
 const o=$G.Tools.open($G.Tools.RECORD,true); const v=o[0],d=o[1]; v.onShow(); const r=script(v,d)||''; shot(name,dc=>v.onUpdate(dc)); console.log(name,'| exited',W.exited,'| buzz',JSON.stringify(W.buzz),'| asked',W.asked.map(a=>a[0]).join(' '),r); return [v,d]; }
const ans=(c,o)=>{const a=W.asked[W.asked.length-1]; a[2].invoke(c,o?new Map(Object.entries(o)):null);};
run('asking',()=>{});
run('started',()=>{ans(200,{on:true,secs:0,began:true});tickTo(W.timer+3000);});
run('started, 5 s later',()=>{ans(200,{on:true,secs:0,began:true});tickTo(W.timer+5000);});
run('was recording already',()=>{ans(200,{on:true,secs:725,began:false});tickTo(W.timer+6000);ans(200,{on:true,secs:731});});
run('stop',(v,d)=>{ans(200,{on:true,secs:725,began:false});d.act();ans(200,{on:false,secs:731});});
run('no answer',()=>{for(let i=0;i<3;i++){ans(-104);tickTo(W.timer+800);}});
run('unknown watch',()=>{ans(403);});
run('phone said no',()=>{ans(200,{on:false,secs:0});});
