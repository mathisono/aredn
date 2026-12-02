// Execute the actual helper argument path; module writes and exit are isolated.
const fn=loadfile((getenv('TIME_ROOT')||'files')+'/usr/local/bin/aredn-time-status',{raw_mode:true});
let count=0;
for(let test in [
    {args:['daemon','2'],expected:['daemon',null,2]},
    {args:['daemon','16'],expected:['daemon',null,16]},
    {args:['daemon',''],expected:['daemon',null,null]},
    {args:['daemon','bad'],expected:['daemon',null,null]},
    {args:['oneshot','aredn.pool.ntp.org'],expected:['oneshot','aredn.pool.ntp.org',null]},
    {args:['oneshot','2001:db8::123'],expected:['oneshot','2001:db8::123',null]},
    {args:['invalid','peer'],expected:['invalid','peer',null],fail:true},
    {args:['oneshot','peer'],expected:['oneshot','peer',null],fail:true}
]) {
    let args=null,status=null;
    const scope={ARGV:test.args,require:()=>({record:(mode,endpoint,stratum)=>{args=[mode,endpoint,stratum];return !test.fail;}}),exit:code=>{status=code;}};
    call(fn,scope,scope);
    if(sprintf('%J',args)!==sprintf('%J',test.expected)||status!==(test.fail?1:0))die('FAIL: helper arguments/result\n');
    count++;print(`PASS: helper ${test.args[0]} arguments, unknown stratum and exit result\n`);
}
print(`${count} native helper argument checks passed\n`);
