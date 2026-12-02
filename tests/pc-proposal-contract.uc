// Isolated contract probe of an unmerged upstream Time handler.
// All clock and marker writes are mocked; this file is not production code.
const template=loadfile(getenv('UPSTREAM_PC_SOURCE'),{raw_mode:false});
let observations=[];
for(let result in [0,1]) {
    let commands=[],writes=[];
    const scope={
        request:{env:{REQUEST_METHOD:'PUT'},args:{time_from_pc:'1796200000'}},
        system:command=>{push(commands,command);return result;},
        fs:{writefile:(path,value)=>{push(writes,{path,value});return length(value);}}
    };
    call(template,scope,scope);
    if(length(commands)!==1 || index(commands[0],'/bin/date -s @1796200000')!==0)
        die('FAIL: proposal no longer matches this clock-handler probe\n');
    const marked=length(filter(writes,w=>w.path==='/tmp/timesync'&&w.value==='pc'))>0;
    push(observations,{clock_exit:result,marker_written:marked,
        successful_command_required:result===0||!marked});
}
printf('%J\n',{isolated:true,actual_clock_or_cache_writes:false,observations});
