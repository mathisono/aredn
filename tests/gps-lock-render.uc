// Actual current templates, v2 evidence modules, and isolated filesystem scope.
import * as fs from "fs";
const gpslock=require("aredn.gpslock");
const timestatus=require("aredn.timestatus");
const root=getenv("TIME_ROOT") || "files";
const output=getenv("GPS_OUTPUT");
const health=loadfile(root+"/app/partial/health.ut",{raw_mode:false});
const popup=loadfile(root+"/app/main/status/e/time.ut",{raw_mode:false});
let checks=0, active={}, reads=[], stats=[], requires=0;
const io=[];
function check(ok,msg) { if(!ok) die(`FAIL: ${msg}\n`); checks++; print(`PASS: ${msg}\n`); }
const local={state:"locked",reason:"GPS locked (3D fix)",checked_uptime:1000,source:{kind:"local",endpoint:"/dev/ttyACM0"}};
const network={...local,source:{kind:"network",endpoint:"fe80::1234%br-dtdlink"}};
const update={version:2,kind:"gps",source:"gps",endpoint:"/dev/ttyACM0",outcome:"success",checked_uptime:990,
    sync_epoch:1794693034,sync_uptime:990,marker_mtime:123};
const ntp={version:2,kind:"ntp",mode:"oneshot",endpoint:"aredn.pool.ntp.org",checked_uptime:990,
    sync_epoch:1794693034,sync_uptime:990,marker_mtime:123};
const cases=[
 {name:"gps-disabled",enabled:false,sync:"",label:"STATUS UNKNOWN",state:"pending"},
 {name:"gps-no-receiver",cache:{state:"error",reason:"GPS source not found",discovery:true,checked_uptime:400},label:"ERROR · GPS",state:"error"},
 {name:"gps-discovery",cache:{state:"pending",reason:"Finding GPS source",checked_uptime:1000},label:"WAITING · GPS",state:"pending"},
 {name:"gps-discovery-expired",cache:{state:"error",reason:"GPS source not found",discovery:true,checked_uptime:300},label:"STATUS UNKNOWN",state:"pending"},
 {name:"gps-waiting",sync:"gps",cache:{...local,state:"pending",reason:"Waiting for GPS satellite lock"},label:"WAITING · GPS",state:"pending"},
 {name:"gps-2d-unverified",sync:"gps",cache:{...local,reason:"GPS locked (2D fix)"},label:"GPS FIX",state:"pending"},
 {name:"gps-3d-unverified",sync:"gps",cache:local,label:"GPS FIX",state:"pending"},
 {name:"gps-success",sync:"gps",cache:local,gpsUpdate:update,label:"LOCKED · GPS",state:"locked",expectHistory:true},
 {name:"gps-failed",sync:"gps",cache:local,gpsUpdate:{...update,outcome:"failed",checked_uptime:1000},label:"ERROR · GPS",state:"error",expectHistory:true},
 {name:"gps-lost-fix",sync:"gps",cache:{...local,state:"pending",reason:"Waiting for GPS satellite lock"},gpsUpdate:update,label:"WAITING · GPS",state:"pending",expectHistory:true},
 {name:"gps-unplugged-fixture",sync:"gps",cache:{...local,state:"error",reason:"GPS receiver connection failed"},gpsUpdate:update,label:"ERROR · GPS",state:"error",expectHistory:true},
 {name:"gpsd-unavailable-fixture",sync:"gps",cache:{...local,state:"error",reason:"GPS receiver connection failed"},label:"ERROR · GPS",state:"error"},
 {name:"gps-network",sync:"network gps",cache:network,gpsUpdate:{...update,source:"network gps",endpoint:network.source.endpoint},label:"LOCKED · GPS",state:"locked",expectHistory:true},
 {name:"gps-history-no-marker",sync:"",cache:{...local,state:"error",reason:"GPS receiver connection failed"},gpsUpdate:{...update,outcome:"no-time",marker_mtime:null},label:"ERROR · GPS",state:"error",expectHistory:true},
 {name:"gps-disabled-history",sync:"gps",enabled:false,gpsUpdate:update,label:"LAST SYNC · GPS",state:"pending",expectHistory:true},
 {name:"gps-stale",sync:"gps",cache:{...local,checked_uptime:800},gpsUpdate:update,label:"LAST SYNC · GPS",state:"pending",expectHistory:true},
 {name:"gps-future",sync:"gps",cache:{...local,checked_uptime:1001},label:"GPS · UNVERIFIED",state:"pending"},
 {name:"gps-malformed",sync:"",cacheRaw:"not-json",label:"STATUS UNKNOWN",state:"pending"},
 {name:"gps-missing",sync:"",label:"WAITING · GPS",state:"pending"},
 {name:"ntp-marker-only",sync:"ntp",enabled:false,label:"LAST SYNC · NTP",state:"pending"},
 {name:"ntp-only",sync:"ntp",enabled:false,ntp,label:"LAST SYNC · NTP",state:"locked",expectHistory:true},
 {name:"ntp-old",sync:"ntp",enabled:false,ntp:{...ntp,checked_uptime:0,sync_uptime:0},now:90000,label:"LAST SYNC · NTP",state:"pending",expectHistory:true},
 {name:"ntp-daemon",sync:"ntp",enabled:false,ntp:{...ntp,mode:"daemon",endpoint:null,stratum:2,sync_epoch:null,sync_uptime:null},label:"SYNCED · NTP",state:"locked"},
 {name:"ntp-unsynced",sync:"ntp",enabled:false,ntp:{...ntp,mode:"daemon",endpoint:null,stratum:16,sync_epoch:null,sync_uptime:null},label:"UNSYNCED · NTP",state:"error"},
 {name:"ntp-missing-stratum",sync:"ntp",enabled:false,ntp:{...ntp,mode:"daemon",endpoint:null,stratum:null,sync_epoch:null,sync_uptime:null},label:"LAST SYNC · NTP",state:"pending"},
 {name:"ntp-daemon-stale",sync:"ntp",enabled:false,ntp:{...ntp,mode:"daemon",endpoint:null,stratum:16,checked_uptime:0,sync_epoch:null,sync_uptime:null},label:"LAST SYNC · NTP",state:"pending"},
 {name:"ntp-and-gps",sync:"ntp",cache:local,ntp,label:"LAST SYNC · NTP",state:"locked",gpsLabel:"GPS LOCK",gpsState:"locked",expectHistory:true},
 {name:"ntp-and-gps-error",sync:"ntp",cache:{...local,state:"error",reason:"GPS receiver connection failed"},ntp,label:"LAST SYNC · NTP",state:"locked",gpsLabel:"GPS ERROR",gpsState:"error",expectHistory:true},
 {name:"ntp-future",sync:"ntp",enabled:false,ntp:{...ntp,checked_uptime:1001},label:"LAST SYNC · NTP",state:"pending"},
 {name:"ntp-marker-mismatch",sync:"ntp",enabled:false,ntp:{...ntp,marker_mtime:124},label:"LAST SYNC · NTP",state:"pending"},
 {name:"ntp-malformed",sync:"ntp",enabled:false,ntpRaw:"[]",label:"LAST SYNC · NTP",state:"pending"},
 {name:"ntp-ipv6-long",sync:"ntp",enabled:false,ntp:{...ntp,endpoint:"fe80::1234:5678:9abc:def0%extremely-long-interface-scope-for-dtdlink-validation"},label:"LAST SYNC · NTP",state:"locked",expectHistory:true},
 {name:"ntp-hostname-long",sync:"ntp",enabled:false,ntp:{...ntp,endpoint:"very-long-native-ntp-hostname-for-line-wrapping-validation.mesh.example.test"},label:"LAST SYNC · NTP",state:"locked",expectHistory:true},
 {name:"gps-escaped",sync:"gps",cache:{...local,state:"error",reason:'GPS "><svg onload="evil()">',source:{endpoint:'/dev/ttyACM0"><img src=x>'}},label:"ERROR · GPS",state:"error"},
 {name:"source-unknown",sync:"unexpected",enabled:false,label:"STATUS UNKNOWN",state:"pending"},
 {name:"pc-disabled",sync:"pc",enabled:false,ntp,gpsUpdate:update,label:"LOCAL PC",state:"pending"},
 {name:"pc-and-gps",sync:"pc",cache:local,ntp,gpsUpdate:update,label:"LOCAL PC",state:"pending",gpsLabel:"GPS LOCK",gpsState:"locked"},
 {name:"pc-and-gps-error",sync:"pc",cache:{...local,state:"error",reason:"GPS receiver connection failed"},ntp,gpsUpdate:update,label:"LOCAL PC",state:"pending",gpsLabel:"GPS ERROR",gpsState:"error"}
];
function now() { return active.now || 1000; }
const virtual={
 readfile:path=>{
    push(reads,path);
    if(path==="/proc/uptime")return "90061 0";
    if(path==="/proc/loadavg")return "0.01 0.02 0.03 1/10 1";
    if(path==="/proc/meminfo")return "MemAvailable: 128000 kB\nMemTotal: 256000 kB\n";
    if(path==="/tmp/timesync")return active.sync || "";
    if(path==="/tmp/gps-lock.json")return active.cacheRaw || (active.cache?sprintf('%J',active.cache):null);
    if(path===timestatus.STATUS)return active.ntpRaw || (active.ntp?sprintf('%J',active.ntp):null);
    if(path===timestatus.GPS_STATUS)return active.gpsUpdate?sprintf('%J',active.gpsUpdate):null;
    return null;
 },
 stat:path=>{push(stats,path);return path==="/tmp/timesync"&&active.sync?{mtime:123}:null;},
 access:()=>false,
 open:()=>{let line="UTC\tUTC0\n";return {read:()=>{let v=line;line="";return v;},close:()=>{}};},
 popen:command=>({read:()=>index(command,"date")>=0?"UTC\n":"Filesystem 1K-blocks Used Available Use% Mounted on\n/dev/root 10000 1000 9000 10% /\n",close:()=>{}})
};
const scope={fs:virtual,clock:()=>[now(),0],localtime:()=>({hour:12,min:34}),
 uci:{get:(name,section,option)=>option==="gps_enable"&&active.enabled!==false?"1":option==="period"?"hourly":"0"},
 auth:{isAdmin:true},includeHelp:false,includeAdvanced:true,
 request:{env:{REQUEST_METHOD:"GET",REQUEST_URI:"status/e/time"},args:{},headers:{}},
 configuration:{getSettingAsString:(name,fallback)=>name==="ntp_server"?"aredn.pool.ntp.org":fallback},
 timezones:{getTimezoneList:()=>({UTC:{tz:"UTC0"}})},
 uciMesh:{get:(name,section,option)=>option==="period"?"hourly":option==="gps_enable"&&active.enabled!==false?"1":"0"},
 _H:()=>""};
scope.require=name=>{requires++;return name==="aredn.gpslock"?{current:()=>gpslock.current(virtual,now())}:
 {current:gps=>timestatus.current(gps,virtual,now()),escapeHtml:timestatus.escapeHtml};};
scope._R=(name,inner)=>{const nested={...scope,inner};return render(call,loadfile(root+"/app/partial/"+name+".ut",{raw_mode:false}),nested,nested);};
const styles=join('\n',map(['user','admin','mobile'],name=>fs.readfile(root+'/app/resource/css/'+name+'.css')));
const theme=fs.readfile(root+'/app/resource/css/themes/light.css');
const healthTag=match(fs.readfile(root+'/app/partial/general.ut'),/<div id="health"[^>]*>/)[0];
function document(body,name) {
 return `<!doctype html><html><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><style>${theme}\n${styles}\nbody{height:auto;overflow:auto;padding:12px}article{max-width:720px;margin:auto;padding:12px;background:var(--default-bg-color)}#health{max-width:100%}.fixture-note{font-size:12px;color:var(--subtitle-fg-color)}</style></head><body class="authenticated"><article><div class="fixture-note">Simulated fixture — ${name}, not a physical receiver test</div><div id="changes"></div><div id="general" class="section">${healthTag}${body}</div></div></article><dialog id="ctrl-modal"></dialog></body></html>`;
}
for(let test in cases) {
 active=test;reads=[];stats=[];requires=0;
 const html=render(call,health,scope,scope);
 check(index(html,`time-sync-status ${test.state}`)>=0 && index(html,test.label)>=0,`${test.name}: native compact state and label`);
 check(requires===0,`${test.name}: compact status has no dynamic module loading`);
 check(length(filter(reads,p=>p==="/tmp/timesync"))===1,`${test.name}: marker read once for primary and secondary badges`);
 const unrelated=test.sync==='ntp'?timestatus.GPS_STATUS:timestatus.STATUS;
 check(index(reads,unrelated)<0&&index(stats,unrelated)<0,`${test.name}: compact status skips unrelated source metadata`);
 push(io,{name:test.name,dynamicModules:requires,reads:[...reads],stats:[...stats]});
 check(index(html,'aria-label=')<0 && index(html,'role="status"')<0,`${test.name}: no new ARIA attributes or status role`);
 check(index(html,'time-sync-detail')<0 && index(html,'time-sync-source')<0,`${test.name}: no visible diagnostic detail lines`);
 const modal=render(call,popup,scope,scope);
 check(index(modal,'u-time-status')<0 && index(modal,'every 30s')<0,`${test.name}: Time dialog is a static snapshot`);
 check(index(modal,'Time status')>index(modal,'name="gps_enable"') && index(modal,'Time status')<index(modal,'id="dialog-done"'),`${test.name}: details below native settings and before footer`);
 check(index(modal,'<svg onload')<0 && index(modal,'<img src=x>')<0,`${test.name}: diagnostic fields escape HTML`);
 if(test.sync==="pc") check(index(modal,'last recorded GPS synchronization')<0 && index(modal,'2026-11-14')<0,`${test.name}: PC never inherits a GPS/NTP timestamp`);
 fs.writefile(`${output}/${test.name}.html`,document(html,test.name));
 fs.writefile(`${output}/${test.name}-partial.html`,html);
 fs.writefile(`${output}/${test.name}-popup.html`,modal);
}
fs.writefile(output+'/render-cases.json',sprintf('%J',cases));
fs.writefile(output+'/compact-io.json',sprintf('%J',io));
print(`${checks} current-template render checks passed\n`);
