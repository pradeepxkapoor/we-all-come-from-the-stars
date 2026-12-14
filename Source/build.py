"""Reproduce the film from its cached fields. See README.md for examples."""
from pathlib import Path
import argparse,subprocess as sp,sys,hashlib,json
HERE=Path(__file__).resolve().parent
ROOT=HERE.parent
DEFAULT_MIX=ROOT/'Film'/'Score'/'Mix.wav'
TITLE="We All Come From the Stars"
NOTE=("Original film and score. Adapted Earth textures by Solar System Scope, "
      "https://www.solarsystemscope.com/textures/ under CC BY 4.0 "
      "https://creativecommons.org/licenses/by/4.0/ rotated, relit and resampled. "
      "Deep Star Maps 2020 by Ernie Wright, NASA/Goddard Space Flight Center Scientific Visualization Studio, "
      "Gaia DR2 ESA/Gaia/DPAC. Solar imagery courtesy of NASA/SDO and AIA. "
      "Cassiopeia A detail from NASA, ESA, CSA, STScI, Danny Milisavljevic (Purdue University), "
      "Ilse De Looze (UGhent), Tea Temim (Princeton University). "
      "Photographs adapted from Andrew Lvov, Maria Budanova (Pristavskaya), see plus and Engin Akyurt on Unsplash. "
      "Molecular data 1HHO by B. Shaanan. Marcellus by Brian J. Bonislawsky. "
      "VSCO 2 CE instrument samples. Recordings by James Heilman MD, Lcporschen and ezwa. "
      "See the accompanying CREDITS.md for sources and licenses.")
def run(*args):
    sp.run([str(k) for k in args],check=True)
def python(module,*args):
    run(sys.executable,'-B',HERE/(module+'.py'),*args)
def unique(p):
    if not p.exists():return p
    i=2
    while True:
        f=p.with_name(p.stem+f'-{i}'+p.suffix)
        if not f.exists():return f
        i+=1
def verify(manifest):
    bad=[]
    checks=json.loads(manifest.read_text('utf-8'))
    for k,v in checks.items():
        p=ROOT/k
        if not p.is_file() or p.stat().st_size!=v['bytes']:
            bad.append(k)
            continue
        with p.open('rb') as f:sha=hashlib.file_digest(f,'sha256').hexdigest()
        if sha!=v['sha256']:bad.append(k)
    if bad:raise SystemExit('Missing or modified files\n'+'\n'.join(bad))
    print('Verified',len(checks),'files with SHA-256')
def credits(folder):
    from os.path import relpath
    from urllib.parse import quote
    src=HERE/'CREDITS.md'
    target=folder/'CREDITS.md'
    if src.resolve()==target.resolve():return
    content=src.read_text(encoding='utf-8')
    for path in ('data','Companion'):
        try:dest=quote(Path(relpath(HERE/path,folder)).as_posix(),safe='/.-_')
        except ValueError:dest=(HERE/path).as_uri()
        content=content.replace(']('+path+'/',']('+dest+'/')
    if target.exists():
        if content==target.read_text(encoding='utf-8'):return
        target=unique(target)
    target.write_text(content,encoding='utf-8')
def assemble(picture,wav,out):
    if not picture.is_file() or not wav.is_file():
        raise FileNotFoundError('A picture stream and a mix are required.')
    out.parent.mkdir(exist_ok=True,parents=True)
    run('ffmpeg','-v','warning','-nostdin','-n','-i',picture,'-i',wav,
        '-map','0:v:0','-map','1:a:0','-map_metadata','-1','-c:v','copy',
        '-c:a','aac','-b:a','320k','-af','aresample=async=1:first_pts=0',
        '-movflags','+faststart','-metadata','title='+TITLE,
        '-metadata','comment='+NOTE,'-metadata','genre=Short film',
        '-metadata','description=A reflection in a human eye opens onto the story of the matter we share.',
        out)
    credits(out.parent)
    print('Movie',out)
def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('task',choices=['verify','stills','draft','master','mix','assemble','audit'])
    parser.add_argument('--out',type=Path,help='Output folder, except for assemble where this is an MP4 name')
    parser.add_argument('--picture',type=Path,help='Finished picture for assemble or complete film for audit')
    parser.add_argument('--sound',type=Path,default=DEFAULT_MIX,help='Use the supplied 48 kHz mix, or a replacement')
    parser.add_argument('--recompose',action='store_true',help='Rebuild music, effects and performances while rendering')
    parser.add_argument('--codec',choices=['mf','nv','h264'],default='mf' if sys.platform=='win32' else 'h264')
    parser.add_argument('--times',nargs='+',type=float,default=[0.61,2.58,5.56,9.18,14.52,17.22,20.38,24.16,27.84,31.66,34.67,854/24,37.33,38.057,41.58,42.24,43.66,46.46,49.64,51.02,53.65,57.92,60.74,62.91,64.57,1619/24,68.28,73.71,1806/24,75.39,78.31,82.57,83.35,88.5])
    a=parser.parse_args()
    if a.task=='verify':
        verify(HERE/'manifest.json')
        return
    if a.task in ['audit','assemble'] and not a.picture:
        parser.error('--picture is required for this task')
    if a.task=='assemble':
        assemble(a.picture,a.sound,unique(a.out or ROOT/'Rebuild'/(TITLE+'.mp4')))
        return
    d=unique(a.out or ROOT/'Rebuild'/a.task)
    d.mkdir(exist_ok=True,parents=True)
    if a.task=='audit':
        python('inspect_cut',a.picture,d/'frames.csv')
        python('continuity',a.picture,d/'motion.csv')
        return
    if a.task=='stills':
        python('render','--width','1920','--production','--out',d,'--times',*a.times)
        return
    if a.task=='mix':
        python('mix','--out',d)
        return
    if a.recompose or not a.sound.exists():
        python('mix','--out',d/'Soundtrack')
        a.sound=d/'Soundtrack'/'Mix.wav'
    pic=d/'Picture.mp4'
    settings=['--width',1920,'--production'] if a.task=='master' else ['--width',1024,'--samples',9,'--quality',.99]
    python('render',*settings,'--out',pic,'--codec',a.codec)
    assemble(pic,a.sound,d/(TITLE+'.mp4'))

if __name__=='__main__':main()
