import os, pathlib, subprocess, tempfile, json, argparse
parser=argparse.ArgumentParser()
parser.add_argument('--root',type=pathlib.Path,required=True)
parser.add_argument('--ucode',type=pathlib.Path,required=True)
args=parser.parse_args()
root=args.root.resolve()
uc=args.ucode.resolve()
hook=(root/'files/etc/hotplug.d/ntp/20-time-status').read_text()
count=0
for source in ['pc','gps','network gps','ntp',None]:
 for action in ['step','stratum','periodic','unsync','other']:
  for stratum in ['1','2','15','16','0','','bad','-1','2x']:
   with tempfile.TemporaryDirectory() as d:
    p=pathlib.Path(d); marker=p/'timesync'; log=p/'calls'
    if source is not None: marker.write_text(source)
    recorder=p/'recorder'
    recorder.write_text('#!/bin/sh\ncat "'+str(marker)+'" > "'+str(log)+'" 2>/dev/null\nexit 7\n')
    recorder.chmod(0o755)
    script=p/'hook';script.write_text(hook.replace('/tmp/timesync',str(marker)).replace('/usr/local/bin/aredn-time-status',str(recorder)))
    r=subprocess.run(['sh',str(script)],env=dict(os.environ,ACTION=action,stratum=stratum),capture_output=True)
    expected='ntp' if action in ['step','stratum','periodic'] and stratum in ['1','2','15'] else source
    assert r.returncode==0,(source,action,stratum,r.stderr)
    actual=marker.read_text() if marker.exists() else None
    assert actual==expected,(source,action,stratum,actual,expected)
    if action!='other': assert log.read_text()==(expected or ''),'recorder must see new marker before recording'
    else: assert not log.exists()
    count+=1
print(f'PASS: {count} shell callback cases, including recorder failure and marker-before-metadata ordering')
# Execute the real metadata recorder and classifier, redirecting only file paths.
with tempfile.TemporaryDirectory() as d:
 p=pathlib.Path(d); marker=p/'timesync'; module=p/'status.uc'
 module.write_text((root/'files/usr/share/ucode/aredn/timestatus.uc').read_text().replace('/tmp/',str(p)+'/'))
 helper=p/'helper.uc';helper.write_text((root/'files/usr/local/bin/aredn-time-status').read_text().replace('require("aredn.timestatus")',f'loadfile({json.dumps(str(module))}, {{raw_mode:true}})()'))
 recorder=p/'recorder';recorder.write_text(f'#!/bin/sh\nexec {uc} -L "{uc.parent}/*.so" {helper} "$@"\n');recorder.chmod(0o755)
 script=p/'hook';script.write_text(hook.replace('/tmp/timesync',str(marker)).replace('/usr/local/bin/aredn-time-status',str(recorder)))
 reader=p/'read.uc';reader.write_text(f'const s=loadfile({json.dumps(str(module))},{{raw_mode:true}})(); print(sprintf("%J",s.current(null)));')
 def current():
  return json.loads(subprocess.check_output([str(uc),'-L',str(uc.parent/'*.so'),str(reader)]))
 def event(action,stratum):
  subprocess.run(['sh',str(script)],env=dict(os.environ,ACTION=action,stratum=stratum),check=True)
 for source in ['pc','gps','network gps']:
  marker.write_text(source);event('periodic','2');v=current()
  assert v['clockSource']=='NTP' and v['clockUpdate']=='Daemon reports synchronized',v
  assert v['lastSync'] is None,'daemon report cannot invent exact synchronization time'
  event('unsync','2');v=current();assert v['clockUpdate']=='Daemon reports unsynchronized',v
  print('PASS: real recorder/classifier',source,'-> synchronized NTP -> unsynchronized NTP')
 marker.write_text('pc');event('unsync','2');assert current()['clockSource']=='Local PC'
 event('periodic','');assert current()['clockSource']=='Local PC'
 print('PASS: unsync/unknown NTP cannot take over PC')
 marker.unlink();marker.mkdir();event('step','2')
 print('PASS: marker write failure leaves callback nonfatal')
