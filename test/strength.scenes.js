W.h=7;W.m=0;W.now=1798761600+4*86400+7*3600; // Tuesday 5 Jan 2027
const sys=System.getClockTime; System.getClockTime=()=>Object.assign(sys(),{timeZoneOffset:0});
Dict$.x=0; const _call=$call; // keys()
function open(st){W.exited=false;W.asked=[];W.buzz=[];W.timers=[];for(const k in W.store)delete W.store[k];if(st)W.store.state=st;W.timer=1000;const v=$new($G.StrengthView,[]);v.onShow();return [v,$new($G.StrengthDelegate,[v])];}
const K=(d,k)=>d.onButton(k), EN=4,UP=13,DN=8,BK=5, pic=(n,v)=>shot(n,dc=>v.onUpdate(dc));
let [v,d]=open(); pic('first time',v); for(let i=0;i<4;i++)K(d,UP); K(d,EN); pic('first time 2',v); K(d,EN); pic('today',v); K(d,EN); tickTo(W.timer+30000); pic('warm-up',v); K(d,EN); pic('push-ups',v); K(d,DN);K(d,DN); pic('did only 6',v); K(d,EN); tickTo(W.timer+12000); pic('rest',v); tickTo(W.timer+19000); pic('squats',v); K(d,BK); pic('BACK',v); K(d,EN); let n=0; while(v._screen!==4&&n++<40){K(d,EN);} pic('how was it',v); K(d,UP); pic('done',v);
console.log(JSON.stringify(W.store)); console.log(W.asked.map(a=>a[0]+' '+(a[1]?JSON.stringify([...a[1]]):'')).join('\n'),'rec',W.rec);
tickTo(W.timer+4000); console.log('exited',W.exited);
