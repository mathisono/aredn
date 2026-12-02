// Native ucode tests for v2 evidence; all filesystem/clock writes are isolated.
const status=require("aredn.timestatus");
let count=0;
function check(ok,message) { if(!ok) die(`FAIL: ${message}\n`); count++; print(`PASS: ${message}\n`); }
const ntp={version:2,kind:"ntp",mode:"oneshot",endpoint:"aredn.pool.ntp.org",checked_uptime:100,
    sync_epoch:1794693034,sync_uptime:100,marker_mtime:123};
const gps={state:"locked",reason:"GPS locked (3D fix)",checked_uptime:100,source:{kind:"local",endpoint:"/dev/ttyACM0"}};
const update={version:2,kind:"gps",source:"gps",endpoint:"/dev/ttyACM0",outcome:"success",checked_uptime:100,
    sync_epoch:1794693034,sync_uptime:100,marker_mtime:123};
let value=status.classify("ntp",gps,ntp,130,123,update);
check(value.clockSource==="NTP" && value.clockUpdate==="One-shot update succeeded", "one-shot success is distinct from current daemon discipline");
check(value.lastSync.time==="2026-11-14 21:50:34 UTC" && value.lastSync.age==="30s ago", "verified history has native UTC timestamp and monotonic age");
for(let endpoint in ["192.0.2.123","2001:db8::123","fe80::123%br-dtdlink","aredn.pool.ntp.org"]) {
    value=status.classify("ntp",null,{...ntp,endpoint},130,123);
    check(value.ntp.endpoint===endpoint, `recorded endpoint is accepted without DNS: ${endpoint}`);
}
value=status.classify("ntp",null,ntp,86501,123);
check(index(value.clockUpdate,"old")>=0 && value.lastSync!==null,"old one-shot synchronization remains explicitly historical");
for(let record in [null,{},[],{...ntp,version:1},{...ntp,checked_uptime:-1},{...ntp,checked_uptime:131},
    {...ntp,checked_uptime:"100"},{...ntp,marker_mtime:124},{...ntp,mode:"other"},{...ntp,endpoint:null},
    {...ntp,endpoint:"bad\nname"},{...ntp,mode:"daemon",endpoint:"invented-peer"}]) {
    value=status.classify("ntp",null,record,130,123);
    check(value.ntp===null && value.lastSync===null,"invalid/mismatched NTP evidence cannot populate history or peer");
}
for(let invalid in [{...ntp,sync_uptime:131},{...ntp,sync_uptime:101},{...ntp,sync_epoch:0},{...ntp,sync_epoch:"1794693034"}])
    check(status.classify("ntp",null,invalid,130,123).lastSync===null,"invalid successful-update metadata is rejected");
for(let stratum in [1,2,15,16,null,"2"]) {
    value=status.classify("ntp",gps,{...ntp,mode:"daemon",endpoint:null,stratum,sync_epoch:null,sync_uptime:null},130,123);
    check(value.lastSync===null && value.ntp.endpoint==="Not reported", "daemon callback cannot fabricate a peer or successful timestamp");
    const expected=type(stratum)!=="int"?"Not reported":stratum<16?"Daemon reports synchronized":"Daemon reports unsynchronized";
    check(value.clockUpdate===expected,"daemon stratum report is classified without invented history");
}
value=status.classify("ntp",gps,{...ntp,mode:"daemon",endpoint:null,stratum:16},1001,123);
check(value.clockUpdate==="Last report is stale" && value.lastSync===null,"stale daemon failure is historical and not successful synchronization");
value=status.classify("gps",gps,null,130,123,null);
check(value.lastSync===null && index(value.clockUpdate,"not verified")>=0,"GPS receiver fix plus native marker is not verified clock synchronization");
for(let source in ["gps","network gps"]) {
    value=status.classify(source,gps,null,130,123,{...update,source});
    check(value.clockSource==="GPS" && value.lastSync!==null && value.clockUpdate==="GPS clock update succeeded", "local/network GPS verified command history is displayed");
}
value=status.classify("gps",{...gps,state:"error"},null,130,123,{...update,outcome:"failed",checked_uptime:125});
check(value.clockUpdate==="GPS clock update failed" && value.lastSync.age==="30s ago","failed update does not erase or advance earlier successful GPS history");
value=status.classify("",gps,null,130,null,{...update,outcome:"no-time",checked_uptime:125,marker_mtime:null});
check(value.clockSource==="Unknown" && value.lastSync.label==="last recorded GPS synchronization" && value.clockUpdate==="No GPS time available", "GPS time loss retains labeled history without inventing a current source");
value=status.classify("gps",gps,null,791,123,update);
check(value.clockUpdate==="Last GPS update is old" && value.lastSync!==null,"GPS historical timestamp persists after current-update window");
for(let record in [{...update,version:1},{...update,checked_uptime:131},{...update,sync_uptime:131},{...update,marker_mtime:124},
    {...update,source:"ntp"},{...update,endpoint:""},{...update,outcome:"invented"}])
    check(status.classify("gps",gps,null,130,123,record).lastSync===null,"invalid GPS evidence cannot certify a clock update");
for(let selected in [null,gps,{...gps,state:"error"}]) {
    value=status.classify("pc",selected,ntp,130,123,update);
    check(value.clockSource==="Local PC" && value.lastSync===null && value.ntp===null && index(value.clockUpdate,"not verified")>=0,
        "PC marker remains manual/unverified and does not reuse prior GPS/NTP history");
}
for(let source in ["pc","gps","network gps","ntp","unknown",""]) {
    const expected=source==="pc"?"Local PC":source==="ntp"?"NTP":source==="gps"||source==="network gps"?"GPS":"Unknown";
    check(status.classify(source,gps,ntp,130,123,{...update,source}).clockSource===expected,`source transition remains explicit: ${source}`);
}
check(status.escapeHtml('<x "a" & \'b\'>')==='&lt;x &quot;a&quot; &amp; &#39;b&#39;&gt;',"all dynamic popup HTML metacharacters are escaped");
function fixture(marker) {
    const f={data:{"/tmp/timesync":marker},writes:0,renames:0,removed:[],short:false,failRename:false};
    f.files={readfile:path=>f.data[path] || null,stat:path=>path==="/tmp/timesync"&&f.data[path]?{mtime:123}:null,
        readlink:()=>"123",writefile:(path,data)=>{f.writes++;f.data[path]=data;return f.short?1:length(data);},
        rename:(from,to)=>{f.renames++;if(f.failRename)return false;f.data[to]=f.data[from];delete f.data[from];return true;},
        unlink:path=>{push(f.removed,path);delete f.data[path];}};
    return f;
}
let f=fixture("ntp");
check(status.record("oneshot","time.example",null,f.files,1000,1794693034),"one-shot recorder publishes actual successful target");
let saved=json(f.data[status.STATUS]);
check(saved.version===2 && saved.sync_uptime===1000 && saved.sync_epoch===1794693034,"only a successful one-shot event creates new sync history");
check(status.record("daemon",null,2,f.files,1030,1794693064),"periodic daemon observation can be recorded");
saved=json(f.data[status.STATUS]);
check(saved.sync_epoch===null && saved.sync_uptime===null,"daemon observation cannot become a synchronization timestamp");
check(!status.record("daemon","guessed-peer",2,f.files,1000,1794693034),"daemon recorder rejects guessed peer");
check(!status.record("oneshot",null,null,f.files,1000,1794693034),"one-shot recorder requires an actual target");
f=fixture("gps");
check(!status.record("oneshot","time.example",null,f.files,1000,1794693034) && f.writes===0,"recorder never changes native marker ownership");
check(status.recordGps("gps","/dev/ttyACM0","success",f.files,1000,1794693034),"successful native GPS command gets its own verified record");
check(status.recordGps("gps","/dev/ttyACM0","failed",f.files,1600,1794693634),"later failed GPS command is observed");
saved=json(f.data[status.GPS_STATUS]);
check(saved.outcome==="failed" && saved.sync_uptime===1000 && saved.sync_epoch===1794693034,"failed GPS command retains but does not advance successful history");
check(status.recordGps("gps","/dev/ttyACM0","no-time",f.files,2200,1794694234),"GPS no-time event is observed separately");
saved=json(f.data[status.GPS_STATUS]);
check(saved.sync_uptime===1000 && saved.outcome==="no-time","receiver loss cannot erase valid recorded history");
check(status.recordGps("gps","/dev/ttyACM1","failed",f.files,2300,1794694334),"source switch is recorded");
check(json(f.data[status.GPS_STATUS]).sync_uptime===null,"new receiver does not inherit the previous receiver's successful timestamp");
for(let mode in ["short","failRename"]) {
    f=fixture("ntp");f[mode]=true;
    check(!status.record("oneshot","time.example",null,f.files,1000,1794693034) && !f.data[status.STATUS] && length(f.removed)===1,
        `${mode} discards unpublished cache without a partial success`);
}
for(let raw in [null,"bad-json","{}","[]","null"]) {
    f=fixture("ntp");f.data[status.STATUS]=raw;
    check(status.current(gps,f.files,130).lastSync===null,"missing/malformed cache degrades without inventing history");
}
f=fixture("pc");f.data[status.STATUS]=sprintf('%J',ntp);f.data[status.GPS_STATUS]=sprintf('%J',update);
const read=[];const reader={...f.files,readfile:path=>{push(read,path);return f.files.readfile(path);}};
value=status.current(gps,reader,130);
check(value.clockSource==="Local PC" && length(read)===1 && read[0]==="/tmp/timesync", "PC current-state read does not consult old GPS/NTP history");
print(`${count} time status/source checks passed\n`);
