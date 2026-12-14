"""Check the delivered stereo stream against its 48 kHz reference mix."""
from pathlib import Path
import argparse, json, hashlib
import subprocess as sp
import soundfile as sf
from scipy import signal
import numpy as np

def clock(movie,reference):
    samples,rate=sf.read(reference,dtype='float32',always_2d=True)
    assert rate==48000 and samples.shape==(90*rate,2),'Expected the complete stereo mix'
    info=json.loads(sp.check_output(['ffprobe','-v','error','-show_entries',
        'stream=codec_name,avg_frame_rate,width,height,nb_frames,duration,start_time,bit_rate,color_space,channels,sample_rate',
        '-of','json',str(movie)]))
    stream=next(s for s in info['streams'] if s.get('channels'))
    assert int(stream['sample_rate'])==rate and int(stream['channels'])==2
    assert abs(float(stream['duration'])-90)<1e-5 and abs(float(stream['start_time']))<1e-5
    pcm=sp.check_output(['ffmpeg','-nostdin','-v','error','-i',str(movie),'-map','0:a:0','-f','f32le','-'])
    decoded=np.frombuffer(pcm,'<f4').reshape(-1,2)
    assert len(decoded)>=len(samples)
    assert np.isfinite(decoded).all() and not np.any(decoded[86*rate:]),'The end title should be silent'
    results=[]
    for t in [0.,5.,10.,20.,24.5,31.,38.,41.,45.,49.,53.,58.,62.,65.,70.,77.,82.,84.]:
        lo=int(t*rate)
        a=samples[lo:lo+rate].mean(1)
        b=decoded[lo:lo+rate].mean(1)
        peak=int(np.argmax(signal.correlate(b,a,mode='full')))-len(a)+1
        match=round(float(np.corrcoef(a,b)[0,1]),6)
        assert peak==0 and match>.995,(t,peak,match)
        results.append(dict(seconds=t,offset_samples=peak,correlation=match))
    with movie.open('rb') as handle:digest=hashlib.file_digest(handle,'sha256').hexdigest()
    return dict(file_sha256=digest,streams=info['streams'],samples_per_channel=len(decoded),
                last_nonzero_sample=int(np.flatnonzero(decoded.any(axis=1))[-1]),windows=results)
if __name__=='__main__':
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('movie',type=Path)
    p.add_argument('output',type=Path)
    p.add_argument('--mix',type=Path,default=Path(__file__).resolve().parents[1]/'Film/Score/Mix.wav')
    a=p.parse_args()
    checks=clock(a.movie,a.mix)
    a.output.parent.mkdir(parents=True,exist_ok=True)
    with a.output.open('x',encoding='utf8') as f:json.dump(checks,f,indent=2)
    print('Decoded samples per channel',checks['samples_per_channel'])
    print('Aligned windows',len(checks['windows']),'Minimum correlation',min(q['correlation'] for q in checks['windows']))
    print('SHA-256',checks['file_sha256'])
