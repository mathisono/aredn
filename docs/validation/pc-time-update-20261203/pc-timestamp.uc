const m=require('aredn.timestatus');
let count=0;
function check(ok,msg){if(!ok)die('FAIL: '+msg+'\n');count++;}
let storage={'/tmp/timesync':'pc'},writeOK=true,renameOK=true;
const files={readfile:p=>storage[p],stat:p=>p==='/tmp/timesync'?{mtime:123}:null,readlink:()=> '999',
 writefile:(p,v)=>{if(!writeOK)return 0;storage[p]=v;return length(v);},
 rename:(a,b)=>{if(!renameOK)return false;storage[b]=storage[a];delete storage[a];return true;},unlink:p=>{delete storage[p];return true;}};
check(m.recordPc(files,100,1796356800),'record successful update');
let v=m.current(null,files,160);
check(v.clockUpdate==='Manual PC update succeeded' && v.lastSync.time==='2026-12-04 04:00:00 UTC' && v.lastSync.age==='1m 0s ago','timestamp and monotonic age');
const good=storage[m.PC_STATUS];
for(let record in [null,[],{version:2,kind:'pc',checked_uptime:161},{...json(good),marker_mtime:124},{...json(good),sync_uptime:101},{...json(good),sync_epoch:null}]){
 storage[m.PC_STATUS]=sprintf('%J',record);check(m.current(null,files,160).lastSync===null,'reject invalid or mismatched receipt');
}
storage[m.PC_STATUS]=good;check(m.current(null,files,50).lastSync===null,'reject reboot/future receipt');
storage['/tmp/timesync']='ntp';check(!m.recordPc(files,160,1796356860),'do not record against other marker');check(m.current(null,files,160).lastSync===null,'NTP does not inherit PC history');
storage['/tmp/timesync']='pc';writeOK=false;check(!m.recordPc(files,160,1796356860),'write failure');writeOK=true;renameOK=false;check(!m.recordPc(files,160,1796356860),'rename failure');
const template=loadfile('files/app/main/status/e/time.ut',{raw_mode:false});
for(let exitCode in [0,1])for(let value in ['1796356800','0','4102444800','invalid'])for(let markerOK in [true,false]){
 let writes=[],commands=[],records=0,unlinks=0;
 const scope={request:{env:{REQUEST_METHOD:'PUT'},args:{time_from_pc:value}},
 configuration:{prepareChanges:()=>{},saveSettings:()=>{}},uciMesh:{commit:()=>{}},_R:()=>'',print:()=>{},
 system:cmd=>{push(commands,cmd);return exitCode;},fs:{unlink:()=>{unlinks++;},writefile:(p,v)=>{push(writes,[p,v]);return markerOK?length(v):0;}},
 require:()=>({recordPc:()=>{records++;}})};
 call(template,scope,scope);const valid=value==='1796356800';const success=valid&&exitCode===0;
 check(length(commands)===(valid?1:0)&&length(writes)===(success?1:0)&&unlinks===(success?1:0)&&records===(success&&markerOK?1:0),'handler success/failure/bounds/marker guard');
}
print(count+' PC timestamp/handler checks passed (all clock and file writes mocked)\n');
