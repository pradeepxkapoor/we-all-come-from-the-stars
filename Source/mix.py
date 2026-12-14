"""Rebuild the four aligned stems, cue list, MIDI sketch and 48 kHz mix."""
from orchestra import *
from music import write,score_files
from journey import actual
from sound import simulation_features,cosmos,ocean,body
import argparse
STEMS=['Orchestra','Stellar sound','Water and air','Heartbeat and breath']
def build(out):
    out.mkdir(exist_ok=True,parents=True)
    print('Orchestration',flush=True)
    orch=write(Orchestra())
    score_files(orch.events,out)
    music=orch.finish()
    del orch
    web,gas=simulation_features()
    print('Control envelopes from the simulation',np.round(web,3),np.round(gas[[0,7,14,20]],3),flush=True)
    layers=[music]
    for title,build_fx in zip(STEMS[1:],[lambda:cosmos(web,gas),ocean,body]):
        print(title,flush=True)
        layers.append(build_fx())
    for i,x in enumerate(layers):
        # Apply the same vacuum to the orchestral hall and the stellar field.
        bus_gain(x,[(0.,-100),(.082,-36),(.41,-3.6),(.76,0),(actual(24.812),0),(actual(24.971),-53),(actual(25.297),-53),(actual(25.328),0),(84.12,0),(85.41,-11),(85.87,-68),(86.0,-113)])
        x[int(85.92*RATE):]=0
        sf.write(out/(STEMS[i]+'.wav'),x,RATE,subtype='FLOAT')
        print(STEMS[i],rms(x),np.max(np.abs(x)),flush=True)
    return layers
def master(layers,out):
    music,space,water,human=layers
    bus_gain(music,[(actual(at),value) for at,value in [(0,0),(7,0),(11,.41),(18.5,0),(23,-.7),(25.5,-.1),(26.5,1.),(31,1.),(36,.18),(41,-.45),(48,0),(51,-.95),(57,1.21),(61,-.2),(62.5,-2.41),(64,-3.64),(68.65,-3.82),(70,-1.65),(72.25,-1.46),(74,0),(77,.81),(81,.00)]])
    bus_gain(space,[(actual(at),value) for at,value in [(0,-.73),(7,-.38),(12,0),(18,-.51),(24,-1.16),(25.44,-2.61),(27,-1.2),(35,0),(40,-.51),(44.29,-1.22),(49,0)]])
    bus_gain(water,[(actual(at),value) for at,value in [(0,0),(51,0),(53,1.26),(58,1.21),(61,0),(76,2.33)]])
    bus_gain(human,[(actual(at),value) for at,value in [(0,0),(66,0),(72,-.24),(74,1.55),(78,2.24)]])
    mix=filt(music+space+water+human,23,18800,2)
    # A broad presence dip timed to the riser and first flash, leaving the
    # sub band intact. Forward and reverse filtering avoids a timing shift.
    i=int(actual(23.55)*RATE); j=int(actual(26.95)*RATE)
    band=dsp.butter(2,[2840,5530],btype='bandpass',fs=RATE,output='sos')
    glaze=dsp.sosfiltfilt(band,mix[i:j],axis=0)
    mix[i:j]-=.302*glaze*env(clock((j-i)/RATE),(j-i)/RATE,.68,.93)[:,None]
    # Gentle programme compression with the strongest low end kept central.
    bass=filt(mix,None,108,2)
    mix+=.71*(bass.mean(1,keepdims=True)-bass)
    peak=np.sqrt(np.maximum(1.e-9,uniform_filter1d(np.mean(mix**2,axis=1),int(.154*RATE))))
    atten=np.maximum(.0,20*np.log10(peak+1e-6)+19.6)
    reduction=.535*uniform_filter1d(atten,int(.091*RATE))
    mix*=db(-reduction)[:,None].astype('f4')
    # One constant overall gain preserves the contrast of the quiet passages.
    lufs,peak,lra=measured_lufs(mix)
    print('Pre-master',lufs,peak,lra,flush=True)
    level=-14.12-lufs
    for _ in range(2):
        y,gain=limiter(mix*float(db(level)),-1.94)
        lufs,peak,lra=measured_lufs(y)
        print('Master',lufs,peak,lra,'gain',round(level,2),'limiter engaged',round(float((gain<.975).mean())*100,2),'percent',flush=True)
        if abs(lufs+14.12)<.18:break
        level+=-14.12-lufs
    if peak>-1.59:
        shift=-1.59-peak
        y*=db(shift);level+=shift;lufs+=shift;peak+=shift
    y[int(85.92*RATE):]=0
    sf.write(out/'Mix.wav',y,RATE,subtype='PCM_24')
    (out/'Measurements.json').write_text(json.dumps({'loudness_lufs':lufs,'true_peak_dbtp':peak,'loudness_range_lu':lra,'gain_db':level},indent=2)+'\n')
if __name__=='__main__':
    p=argparse.ArgumentParser()
    p.add_argument('--out',type=Path,required=True)
    p.add_argument('--remix',action='store_true',help='Reuse the existing stems in this output folder')
    args=p.parse_args()
    folder=args.out
    if args.remix:
        layers=[sf.read(folder/(name+'.wav'),dtype='float32')[0] for name in STEMS]
    else:layers=build(folder)
    master(layers,folder)
