from pathlib import Path
import json,wave,hashlib
import numpy as np
R=Path(__file__).resolve().parents[1];P=R/'editions/english-v1.0.2/project';A=P/'assets/jam';SR=48000
policy=json.loads((A/'opus_music_policy.json').read_text(encoding='utf8'))
def read(path):
 with wave.open(str(path)) as f:
  assert f.getsampwidth()==2 and f.getframerate()==SR
  return np.frombuffer(f.readframes(f.getnframes()),dtype='<i2').astype(float).reshape(-1,2)/32768
def db(v):return round(float(20*np.log10(max(v,1e-12))),3)
manifest=json.loads((P/'assets/audio/pcm/score/manifest.json').read_text(encoding='utf8'))
checks=[];music=np.zeros((SR*82,2))
for j,role in enumerate(policy['roles']):
 path=P/'assets/audio/pcm/score/Theme1'/f'{role}.wav'
 entry=next(x for x in manifest['assets'] if x.get('runtime_path')==path.relative_to(P).as_posix())
 assert hashlib.sha256(path.read_bytes()).hexdigest()==entry['runtime_sha256']
 a=read(path);t=np.arange(len(a))/SR;end=38.25 if j==1 else 36
 a*=np.clip(1-(t-end)/7,0,1)[:,None]**2
 for at in [0,SR*36,SR*72]:
  size=min(len(a),len(music)-at);music[at:at+size]+=a[:size]*policy['gains_by_matches'][3][j]
 checks.append({'role':role,'sha256_unchanged':True})
clues=np.zeros((SR*9,2));silent=[]
for role in ['counter','window','door']:
 for kind in ['a','b']:
  a=read(A/'audio'/f'{role}_{kind}.wav')
  assert len(a)==round(4.5*SR)
  assert np.count_nonzero(a[round(2.25*SR):])==0
  silent.append(role+'_'+kind)
 # Conservative A/B mixed upper bound, not an assumed identical-signal gain.
 v=np.maximum(abs(read(A/'audio'/f'{role}_a.wav')),abs(read(A/'audio'/f'{role}_b.wav')))
 clues+=np.tile(v,(2,1))*.6
rain=read(A/'audio/rain.wav');clues+=np.tile(abs(rain),(2,1))*policy['rain_gain']
peak=float(abs(music).max());bound=peak+float(clues.max());assert bound<10**(-1/20)
result={'music_with_all_tails_peak_dbfs':db(peak),'conservative_all_music_plus_clues_plus_one_rain_bound_dbfs':db(bound),'clues_digital_silence_verified':silent,'sources':checks,'active_music_roles_max':3,'tail_banks_max':2,'reference_has_single_rain':True,'notes':'Sample peaks and conservative amplitude bounds only; no human listening, true-peak or LUFS claim.'}
(R/'playtest/closing-track-demo/opus-mix-measurements.json').write_text(json.dumps(result,indent=2),encoding='utf8');print(json.dumps(result))
