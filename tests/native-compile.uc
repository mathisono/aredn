// Compile the actual candidate without executing native manager/clock code.
import * as fs from 'fs';
const root=getenv('TIME_ROOT') || 'files';
let count=0;
for (let name in ['app/partial/health.ut','app/main/status/e/time.ut',
                 'usr/share/ucode/aredn/timestatus.uc','usr/share/ucode/aredn/gpslock.uc',
                 'usr/local/mgr/gps.uc','usr/local/bin/aredn-time-status']) {
    const fn=loadfile(root+'/'+name,{raw_mode:!match(name,/\.ut$/)});
    if(type(fn)!=='function')die('FAIL: could not compile '+name+'\n');
    count++;print('PASS: compiled '+name+'\n');
}
for(let name in ['app/main/u-time-status.ut','app/partial/time-status.ut']) {
    if(fs.access(root+'/'+name))die('FAIL: obsolete dynamic dialog file remains\n');
    count++;print('PASS: removed '+name+'\n');
}
print(`${count} native compilation/removal checks passed\n`);
