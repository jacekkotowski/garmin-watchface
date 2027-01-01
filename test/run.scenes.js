W.h=7;W.m=0;W.now=1798761600+4*86400+7*3600; const sys=System.getClockTime; System.getClockTime=()=>Object.assign(sys(),{timeZoneOffset:0});
W.timer=1000; W.buzz=[]; for(const k in W.store)delete W.store[k];
const w=$new($G.Workout,[]); const v=$new($G.RunView,[w]); const pic=n=>shot(n,dc=>v.onUpdate(dc));
w.prepare(); v.onShow&&v.onShow(); pic('alone'); w.onPlan(toM({run:30,walk:30,warm:180,push:10})); pic('phone plan'); console.log('times',w.times,w.warm);
const ch=w.begin?'begin':'?'; console.log(Object.getOwnPropertyNames(Object.getPrototypeOf(w)).join(' '));
const at=s=>{tickTo(1000+s*1000);return [s,w.isWalking()?'walk':'run',w.left()].join(' ')};
w.begin(w.times); const log=[]; for(const s of [0,60,179,180,181,209,210,239,240,241]){log.push(at(s)); if(s===60||s===190)pic('warm-up walk');} at(250); pic('run'); console.log(log.join(' | '));
w.begin($arr(0).concat([60,30])); console.log('new times', at(252), at(311)); at(1300); console.log('saved',w.finish(),JSON.stringify(W.store.done));
