"""Use delivered RinGin stems unchanged; synthesize only non-tonal puzzle cues."""
from pathlib import Path
import wave,json,itertools
import numpy as np
R=Path(__file__).resolve().parents[1]; P=R/'editions/english-v1.0.2/project'
A=P/'assets/jam'; SR=48000; N=round(SR*4.5); BEAT=.75
policy=json.loads((A/'opus_music_policy.json').read_text(encoding='utf8'))
def read(path):
 with wave.open(str(path)) as f:
  assert f.getframerate()==SR and f.getsampwidth()==2
  return np.frombuffer(f.readframes(f.getnframes()),dtype='<i2').reshape(-1,2)/32768.
report={}
def write(key,data):
 assert np.isfinite(data).all() and abs(data).max()<.98
 with wave.open(str(A/'audio'/f'{key}.wav'),'wb') as f:
  f.setparams((2,2,SR,0,'NONE','not compressed'));f.writeframes((data*32767).astype('<i2').tobytes())
 report[key]={'peak_dbfs':float(20*np.log10(max(abs(data).max(),1e-9))),'rms_dbfs':float(20*np.log10(max(np.sqrt(np.mean(data*data)),1e-9))),'seconds':len(data)/SR}
rng=np.random.default_rng(20261104); bank={}
for role,offset in [('counter',0),('window',0),('door',0)]:
 for pattern,lengths in [('a',policy['clue_a_beats']),('b',policy['clue_b_beats'])]:
  v=np.zeros(N)
  for repeat in range(1):
   cursor=(repeat*6+offset)*BEAT
   for duration in lengths:
    count=round(duration*BEAT*SR);t=np.arange(count)/SR
    # A short dry stroke plus a very quiet rolled sustain, not a pitched melody or continuous noise floor.
    noise=rng.normal(0,1,count); smooth=np.convolve(noise,np.ones(9)/9,mode='same')
    env=np.minimum(t/.004,1)*np.minimum((duration*BEAT-t)/.015,1)
    resonance={'counter':180,'window':230,'door':140}[role]
    pulse=(smooth*.008+np.sin(2*np.pi*resonance*t)*np.exp(-t/.035)*.09)*env
    at=round(cursor*SR);v[at:at+count]+=pulse[:min(count,N-at)];cursor+=duration*BEAT
  bank[role+'_'+pattern]=np.column_stack([v,v]);write(role+'_'+pattern,bank[role+'_'+pattern])
noise=rng.normal(0,1,N);s=np.fft.rfft(noise);freq=np.fft.rfftfreq(N,1/SR);s*=np.minimum(freq/250,1)/(1+(freq/3800)**2)
rain=np.fft.irfft(s,n=N);rain*=.04/max(abs(rain));rain=np.column_stack([rain,rain]);write('rain',rain);write('quiet',np.zeros((N,2)))
for env in ['rain','quiet']:
 ref=bank['counter_a'][:round(3.2*BEAT*SR)].copy()
 if env=='rain': ref+=rain[:len(ref)]*.5
 ref[-480:]*=np.linspace(1,0,480)[:,None];write('ref_'+env,ref)
base=P/'assets/audio/pcm/score'
a=read(base/'Theme1/Piano_Accompaniment.wav');b=read(base/'Theme1/Piano_MainMelody.wav')
out=np.zeros((max(len(a),len(b)),2));out[:len(a)]+=a*.9;out[:len(b)]+=b*.8
write('outro',out) # No independent stem normalization.
score={'bpm':80,'meter':'3/4','bars':16,'loop_beats':48,'loop_seconds':36,'loop_frames':SR*36,'clue_loop_seconds':4.5,'sample_rate':SR,'provenance':'RinGin Theme1 adaptive stems and phase-continuous ending; Opus reviewed configuration. Neutral puzzle cues only are synthesized; original stems unchanged.','music_gain':.9,'melody_gain':.8,'clue_family':'one bar in 3/4, repeats every two bars; no embedded ambient layer'}
(A/'score.json').write_text(json.dumps(score,indent=2),encoding='utf8')
mixes=[]
for x in itertools.product('ab',repeat=3):
 mix=sum(bank[r+'_'+k] for r,k in zip(['counter','window','door'],x))+rain*.5
 mixes.append(float(abs(mix).max()))
report['worst_clues_plus_single_rain_peak']=max(mixes)
report['ambience_instances']=1
(R/'playtest/closing-track-demo/revision-audio-generation.json').write_text(json.dumps(report,indent=2),encoding='utf8')
print('Generated Opus-reviewed 3/4 clues; RinGin Theme1 same-key outro; source stems unchanged')
