from pathlib import Path
import hashlib
import json
import shutil
import zipfile

ROOT=Path(__file__).resolve().parents[1]
PROJECT=ROOT/'editions/english-v1.0.2/project'
BUILD=ROOT/'editions/english-v1.0.2/builds/closing-track-demo'
OUT=ROOT/'deliverables/closing-track-demo'
OUT.mkdir(parents=True,exist_ok=True)
shutil.copy2(PROJECT/'docs/closing-track-demo.md',BUILD/'README.md')
shutil.copytree(PROJECT/'licenses',BUILD/'licenses',dirs_exist_ok=True)
archive=OUT/'ClosingTrack-Demo-Windows.zip'
with zipfile.ZipFile(archive,'w',zipfile.ZIP_DEFLATED,compresslevel=6) as bundle:
    for path in sorted(BUILD.rglob('*')):
        if path.is_file(): bundle.write(path,path.relative_to(BUILD))
hashes={str(path.relative_to(ROOT)):hashlib.sha256(path.read_bytes()).hexdigest()
        for path in [BUILD/'ClosingTrack-Demo.exe',archive]}
(OUT/'SHA256SUMS.json').write_text(json.dumps(hashes,indent=2),encoding='utf-8')
print(json.dumps({'zip':str(archive),'bytes':archive.stat().st_size,'exe':str(BUILD/'ClosingTrack-Demo.exe')}))
