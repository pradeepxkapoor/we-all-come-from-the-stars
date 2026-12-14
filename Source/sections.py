"""Build and verify individual sections, then join at integer seconds without a picture transcode."""
import argparse, json, hashlib, subprocess as sp, sys, time
from pathlib import Path
from build import HERE, ROOT, DEFAULT_MIX, TITLE, assemble, unique
from render import FPS, LENGTH
# Frame addresses are absolute even when the sections are made out of order.
SPLITS=(0,33,45,63,72,81,90)
REELS={str(i+1):(a*FPS,b*FPS) for i,(a,b) in enumerate(zip(SPLITS,SPLITS[1:]))}
def check_file(src,n):
    result=sp.check_output(['ffprobe','-v','error','-select_streams','v:0','-show_entries',
        'stream=width,height,pix_fmt,codec_name,r_frame_rate,time_base,nb_frames,duration,color_space',
        '-of','json',str(src)])
    s=json.loads(result)['streams'][0]
    if not (s['width']==1920 and s['height']==1080 and s['r_frame_rate']=='24/1'
            and int(s['nb_frames'])==n and abs(float(s['duration'])-n/FPS)<1e-5
            and s['codec_name']=='h264' and s['color_space']=='bt709' and s['pix_fmt']=='yuv420p'):
        raise ValueError('Wrong section format or frame count: '+str(src)+' '+str(s))
    return s['time_base']
def digest(src):
    with src.open('rb') as f: return hashlib.file_digest(f,'sha256').hexdigest()
def main():
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument('part',nargs='+',choices=list(REELS)+['finish'])
    ap.add_argument('--out',type=Path,default=ROOT/'Rebuild'/'Sections')
    ap.add_argument('--sound',type=Path,default=DEFAULT_MIX)
    ap.add_argument('--codec',choices=['nv','mf','h264'],default='nv')
    a=ap.parse_args()
    if len(set(a.part))!=len(a.part):ap.error('Duplicate section')
    d=a.out.resolve()
    d.mkdir(parents=True,exist_ok=True)
    sources={k:d/f'part{k}.mp4' for k in REELS}
    for part in a.part:
        if part=='finish':
            tim={check_file(sources[k],b-a0) for k,(a0,b) in REELS.items()}
            if len(tim)!=1:raise ValueError('Mismatched time bases')
            concat=unique(d/'sequence.ffconcat')
            concat.write_text('ffconcat version 1.0\n'+''.join(f'file {p.name}\n' for p in sources.values()),encoding='ascii')
            picture=unique(d/'Picture.mp4')
            sp.run(['ffmpeg','-nostdin','-v','error','-n','-f','concat','-safe','1','-i',str(concat),
                 '-map','0:v:0','-c:v','copy','-movflags','+faststart',str(picture)],check=True)
            check_file(picture,FPS*LENGTH)
            out=unique(d/(TITLE+'.mp4'))
            assemble(picture,a.sound,out)
            check_file(out,FPS*LENGTH)
            for p in (picture,out):print(digest(p),p.name,p.stat().st_size,flush=True)
            continue
        start,end=REELS[part]
        path=sources[part]
        if path.exists():raise FileExistsError(str(path)+' exists. Use a fresh output directory.')
        work=unique(d/('running'+part+'.mp4'))
        print('Section',part,'from frame',start,'to',end-1,flush=True)
        sp.run([sys.executable,'-B','-u',str(HERE/'render.py'),'--production','--width','1920',
               '--codec',a.codec,'--from-frame',str(start),'--to-frame',str(end),'--out',str(work)],check=True)
        check_file(work,end-start)
        if path.exists():raise FileExistsError(path)
        work.rename(path)
        print('Section',part,digest(path),path.stat().st_size,flush=True)
if __name__=='__main__':main()
