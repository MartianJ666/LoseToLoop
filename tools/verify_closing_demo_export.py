from pathlib import Path
import json
import os
import subprocess
from uuid import uuid4
ROOT=Path(__file__).resolve().parents[1]
OUT=ROOT/'playtest/closing-track-demo'
env=dict(os.environ); env['APPDATA']=str(ROOT/'.tools/closing-track-export'/uuid4().hex[:10])
Path(env['APPDATA']).mkdir(parents=True,exist_ok=True)
exe=ROOT/'editions/english-v1.0.2/builds/closing-track-demo/ClosingTrack-Demo.exe'
try:
    result=subprocess.run([str(exe),'--audio-driver','Dummy','--resolution','1920x1080','--',
        '--demo-test','--demo-export-qa',f'--demo-qa-output={(OUT/"packed-report.json").as_posix()}'],
        env=env,capture_output=True,timeout=45)
except subprocess.TimeoutExpired as exc:
    output=(exc.stdout or b'').decode('utf-8',errors='replace')+'\n'+(exc.stderr or b'').decode('utf-8',errors='replace')
    (OUT/'packed.log').write_text(output,encoding='utf-8')
    print(output[-3000:])
    raise
text=result.stdout.decode('utf-8',errors='replace')+'\n'+result.stderr.decode('utf-8',errors='replace')
(OUT/'packed.log').write_text(text,encoding='utf-8')
issues=[line for line in text.splitlines() if line.startswith(('ERROR:','SCRIPT ERROR:')) and 'root certificate store' not in line]
print(text[-2400:])
assert result.returncode==0 and not issues and 'CLOSING_DEMO_EXPORT_OK' in text
report=json.loads((OUT/'packed-report.json').read_text(encoding='utf-8'))
assert report['failures']==[]
print('PACKED_DEMO_VERIFIED',report['checks'])
