// The watch's rules (Monkey C, run as it is) against the phone's engine: random people, 60 days each.
const fs=require('fs'),vm=require('vm'),P=require(require('path').resolve(process.argv[2]));
const c=vm.createContext({console,Map,Object,Array,JSON,Proxy,Date});
vm.runInContext(fs.readFileSync(__dirname+'/rt.js','utf8')+'\nwith($G){'+fs.readFileSync(process.argv[3],'utf8')+'}\nthis.R=$G.Rules;this.toM=toM;this.$n=$n;',c);
let seed=7; const rnd=n=>{seed=(seed*1103515245+12345)&0x7fffffff;return seed%n;};
const key=n=>new Date(n*864e5).toISOString().slice(0,10); let sessions=0,bad=0,moves=0;
for(let who=0;who<300&&bad<5;who++){
  const S=P.newState(); S.cap={std:3+rnd(40),squat:5+rnd(60),uneven:3,bulg:3}; S.prefs.rounds=3+rnd(4); let day=20000+rnd(900); S.capAt=key(day-rnd(3)); S.testAt=S.capAt;
  let local=c.toM(P.watchState(S));
  for(let t=0;t<60;t++){
    day+=rnd(12)===0?3+rnd(60):1+rnd(2); const k=key(day),[y,m,d]=k.split('-').map(Number),date=new Date(y,m-1,d);
    const en=P.missed(S,date)?'exhausted':'normal', ses=P.buildSession(S,date,en);
    const mine=c.R.session(local,day), a=ses.steps.map(s=>s.t==='set'?(s.v==='std'?'p':'s')+s.target:s.t[0]+s.secs).join('_'), b=mine.map(x=>'wpsr'[x[0]]+x[1]).join('_');
    if(a!==b){bad++;console.log('PLAN',who,t,k,en,JSON.stringify(P.watchState(S)),'\n phone',a,'\n watch',b);break;}
    sessions++; const made=[],goals=[],feel=['easy','ok','ok','hard'][rnd(4)]; const stop=rnd(8)===0?1+rnd(5):99;
    for(let i=0;i<mine.length;i++){ if(mine[i][0]!==1&&mine[i][0]!==2)continue; if(made.length>=stop)break; const g=c.R.target(mine,i,goals,made); ses.done=ses.done||[]; const n=rnd(6)===0?Math.max(0,g-rnd(5)):g;
      const st=ses.steps[i], pg=P.target(ses,st); if(pg!==g){bad++;console.log('TARGET',pg,g);} ses.done.push({v:st.v,side:null,target:pg,done:n,round:st.round}); goals.push(g); made.push(n); }
    const secs=300+rnd(700), before=S.cap.std; const D={kind:'strength',id:String(1e6+who*100+t),day:String(day),secs:String(secs),feel,type:c.R.kind(local,day),back:c.R.isBack(local,day)?'1':'0',ease:String(Math.trunc(c.$n(c.R.ease(local,day))*100+.5)),plan:b,made:goals.map((g,i)=>g+'.'+made[i]).join('_')};
    const T=JSON.parse(JSON.stringify(S)); ses.secs=secs; P.finish(T,ses,feel);
    if(!P.watchTake(S,D)||!P.watchTake(S,D)) {bad++;console.log('take');}
    const strip=x=>{const y=JSON.parse(JSON.stringify(x));delete y.watch;y.log.forEach(e=>delete e.watch);return JSON.stringify(y);};
    if(strip(T)!==strip(S)){bad++;console.log('ENTRY differs',JSON.stringify(T.log.at(-1)).slice(0,300),JSON.stringify(S.log.at(-1)).slice(0,300));break;}
    c.R.finish(local,mine,goals,made,day,feel); if(S.cap.std!==before)moves++;
    const w=P.watchState(S); for(const q of ['push','squat','okp','oks','hp','hs','last','hard','from']) if(c.$n(local.get(q))!==w[q]){bad++;console.log('STATE',q,'watch',c.$n(local.get(q)),'phone',w[q],feel,D.type,D.made);}
    if(bad)break; local=rnd(2)?c.toM(w):(local.set('pace',w.pace),local);
  }
}
console.log('sessions compared',sessions,'numbers moved',moves,'differences',bad);
