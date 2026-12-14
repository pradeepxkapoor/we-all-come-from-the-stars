// Keplerian shear and shadows through a flared protoplanetary disk.
// Density lanes and wakes are a cinematic model, not a fit to the solar nebula.
vec3 rock(vec3 point,vec3 normal,vec3 eye,vec3 key,vec3 tint,float seed){
 float bump=f5(8.*point+seed);
 vec3 N=normalize(normal+.38*flow(11.*point+seed)+.23*flow(35.*point));
 float lit=max(0.,dot(key,N));
 float streak=.6+.41*fn(point*18.+seed,4,.63);
 return tint*(.013+.86*lit)*streak*exp(.75*bump)+vec3(.086,.027,.008)*sq(1.-abs(dot(N,eye)));
}
// A single camera moves from the inclined cloud frame down to grazing
// incidence. One ray and one protostar persist as the gas settles.
void diskCamera(vec2 xy,out vec3 eye,out vec3 rd,out vec3 skyD){
 float F=filmTime;
 float transit=E(40.95,43.87,t);
 float plunge=E(36.08,43.05,t);
 float bend=E(34.12,38.41,F)*(1.-E(39.21,42.18,F));
 eye=vec3(.58-.52*plunge,1.87-1.74*plunge,3.56-1.84*plunge);
 vec3 aimpoint=vec3(.013+.55*transit,.13-.06*plunge,0.);
 rd=filmray(rot(-.27+.35*plunge)*xy,eye,aimpoint,1.04-.12*plunge);
 float swing=.371*bend;
 eye.xz=rot(swing)*eye.xz;
 rd.xz=rot(swing)*rd.xz;
#ifdef FORMING
 if(F<36.64){
    float a=sat(phaseD/6.55);
    float u=E(32.14,37.69,t);
    vec3 oldEye=vec3(-.91+.93*u, .14+.23*gath,2.92-.37*phaseD*.71);
    vec3 focus=vec3(.67*(1.-u),.39*(1.-u),0.);
    vec3 d=filmray(rot(-.12+.13*u)*xy,oldEye,focus,1.04+.19*a);
    oldEye.xy=rot(-.38)*oldEye.xy;
    d.xy=rot(-.38)*d.xy;
    float descent=E(33.59,36.64,F);
    eye=mix(oldEye/DUST_SCALE,eye,descent);
    rd=normalize(mix(d,rd,descent));
 }
#endif
 skyD=rd;
 skyD.xy=rot(.38)*skyD.xy;
 skyD.yz=rot(-.35)*skyD.yz;
 skyD.xz=rot(.34)*skyD.xz;
}
vec3 spaceBehind(vec3 skyD,vec3 rd,float transit){
 float a=E(33.94,37.43,filmTime);
 vec3 env=sky(skyD,.20+.12*a);
 vec3 base=(1.-a)*vec3(.005,.008,.022)*(.71+.4*(rot(.38)*rd.xy).y);
 base+=env*mix(vec3(1.28,1.25,1.52),vec3(.41,.47,.60),a);
 return base*mix(vec3(.8,.85,1.),vec3(1.),a)*(1.-.88*transit);
}
vec3 diskLight(vec3 rd,vec3 eye,vec3 bg,float fade,vec2 xy){

 vec3 cosmos=bg;float hit=100.;vec3 block=vec3(0.);
 float clock=t-36.8;
 float stones=E(36.62,40.86,t);
 // Irregular bodies on slightly inclined orbits. A conservative bound
 // avoids expensive surface evaluations where no solid can be seen.
 for(int i=0;i<261&&filmTime>=34.17;i++){
    float id=float(i);
    vec3 s=hash33(vec3(id,3.102,9.44));
    float rad=.43+1.83*s.x;
    float ang=TAU*s.y+clock*.39/pow(rad,1.5);
    vec3 pos=vec3(cos(ang)*rad,.128*(s.z-.5)*sin(1.36*ang+s.x)+.018*sin(ang*3.+s.y),rad*sin(ang));
    float deposition=E(34.21+rad*.24,35.69+rad*.45,filmTime);
    if(deposition<.001)continue;
    float sz=(.004+.027*pow(s.z,6.))*(.39+stones)*deposition;
    vec3 rel=eye-pos;
    vec2 b=sphere(rel,rd,sz*1.23);
    if(b.x<0.||b.x>hit)continue;
    mat2 tum=rot(id+clock*(.44+s.y*.54));
    vec3 f=vec3(.96,.64+.28*s.x,.80+.18*s.z);
    float h=b.x;
    for(int k=0;k<11;k++){
       vec3 u=(rel+rd*h)/sz;
       u.xy=tum*u.xy;
       float rr=length(u/f)-.91-.19*f3(3.6*u+id);
       if(rr<.013){
          hit=h;
          vec3 N=normalize(u/(f*f));N.xy=transpose(tum)*N.xy;
          block=rock(u,N,rd,normalize(-pos),vec3(.51,.34,.20),id);
          break;
       }
       h+=max(.003,rr*.55)*sz;
       if(h>b.y)break;
    }
 }
 debris(xy,eye,rd,hit,block);
 float distTo=length(eye);
 float near=length(cross(rd,normalize(eye)));
 vec3 tint=vec3(1.22,.53,.189);
 vec3 star=psf(vec2(near,0.),.108/distTo)*tint*1.58;
 star+=vec3(1.,.78,.53)*.0014/(.00033+near*near);
 float ds=.0098/max(.32,quality);
 float fineTime=E(34.33,35.91,filmTime)*(1.-E(38.55,40.08,filmTime));
 ds*=1.-.26*fineTime;
 float st=ds*rng();
 float vis=1.;
 vec3 L=vec3(0.);
 float co=1.;
 vec2 range=sphere(eye,rd,3.32);
 st+=max(0.,range.x);
 float kclock=clock*.42;
 float endT=min(distTo+3.59,hit);
 float settling=1.;
#ifdef FORMING
 float cloudStep=.0138/(DUST_SCALE*max(.3,quality));
 if(filmTime<36.85){
    st=mix(.028/DUST_SCALE+cloudStep*rng(),st,E(35.39,36.84,filmTime));
    endT=min(distTo+mix(2.1/DUST_SCALE,3.59,E(35.8,36.71,filmTime)),hit);
 }
 float a=E(33.65,36.74,filmTime);
 float h=.035+.024*E(32.1,34.07,t)+.077*gath;
 vec3 hue=mix(vec3(.57,.71,1.13),vec3(1.4,.75,.29),gath);
 vec3 young=hue*vec3(.80,.85,1.0)*psf(vec2(near,0.),h)*(.43+gath);
#endif
 for(int i=0;i<1910;i++){
    if(st>endT||vis<.001)break;
    vec3 p=eye+rd*st;
    float r=length(p.xz)+.0001;
    float height=.008+.031*r;
    float skip=max(0.,abs(p.y)-height*4.4);
    float stepSize=ds;
    vec4 gas=vec4(0.);
#ifdef FORMING
    float dist=min(r,3.35);
    float slide=.156*sin(2.*atan(p.z,p.x)+4.*r-1.6*clock);
    settling=E(-.52,1.27,frontR-dist+slide);
    if(settling<.99999){
       gas=collapsingGas(p,rd,settling);
       float stepRatio=E(.0,.39,settling)*ramp(.07,.0,skip);
       stepSize=mix(cloudStep,ds,stepRatio);
    }
#endif
    if(skip>.011&&settling>=.99999){
       st+=max(.01,skip*.80);continue;
    }
    if(r>=.092&&r<3.25&&settling>.00001&&skip<.012){
    float ang=atan(p.z,p.x);
    float turn=kclock/pow(r+.03,1.5);
    vec3 q=vec3(p.x,p.y,p.z);
    q.xz=rot(-turn)*p.xz;
    float spiral=sin(ang*2.+7.*log(r)-.55*kclock);
    float wave=cos(ang*3.+11.*log(r)-1.37*kclock);
    vec3 w=flow(q*3.);
    float f=fn(q*vec3(8.,24.,8.)+1.56*w,4,.62);
    float z=p.y/height+.4*w.y+.24*wave;
    float scale=exp(-abs(z)*1.67);
    float ro=r+.011*f+.024*spiral+.013*wave;
    float ring=.05+.75*gauss((ro-.34)/.115)+.91*gauss((ro-.72)/.086)+.89*gauss((ro-1.105)/.132)+.67*gauss((ro-1.62)/.187)+.62*gauss((ro-2.09)/.24);
    float wake=max(.06,1.+spiral*.58-.18*wave+.64*f);
    float threads=fn(vec3(ro*127.+.51*wave,cos(ang)*1.12,sin(ang)*1.12+z*.8),4,.58);
    float rip=exp(2.15*f+1.51*threads);
    float dust=(.057+1.6*ring*ring)*scale*wake*rip*ramp(3.25,1.9,r)*ramp(.09,.17,r);
    // Fine striae follow the local shear rather than the camera. The
    // overdense ridges occult the illuminated faces behind them.
    float dustAge=E(34.25,35.65,filmTime)*(1.-E(39.43,40.92,filmTime));
    float fineScale=.5+.5*cos(ang*2.+6.83*log(.07+ro)-.61*kclock);
    vec3 lane=vec3(3.81*normalize(q.xz)*(.51+r),ro*55.+1.68*spiral+.64*wave+.27*z);
    float thickness=fn(lane+vec3(1.,1.,.44)*flow(.28*lane),4,.51);
    float forks=fn(lane*vec3(3.68,3.68,2.43)+vec3(.0,.0,z*.22+2.1*thickness),4,.59);
    float ridges=gauss((forks+.41*thickness-.13)*15.)*ramp(-.25,.48,thickness);
    float knots=pow(sat(.45+.39*f+.53*forks+.21*threads),3.);
    float coreGap=.063*gauss((ro-1.338)/.066)+.18*gauss((ro-.535)/.032);
    float leading=E(.38,1.61,r)*ramp(3.21,2.24,r);
    dust*=mix(1.,(.67+.26*ridges+1.61*knots-.52*coreGap)*exp(1.12*thickness+.62*forks),dustAge*leading);
    float tau=.76*dust*settling/height;
    float phase=pow(max(.0,dot(normalize(p),-rd)),6.);
    float direct=1./(.026+r*r);
    float shadow=.09+.91*ramp(.22,2.2,abs(z)+.54*f);
    vec3 emission=tint*(.092+.27*phase)*direct*shadow*exp(.84*f+1.68*threads);
    emission+=vec3(.026,.025,.031)*(.44+1.32*ring)*(.4+1.28*sat(f+.56));
    emission+=vec3(.10,.15,.26)*(.36+.8*phase)*ramp(.63,2.20,r)*ramp(.23,.88,f);
    float fil=fn(q*vec3(34.,69.,38.)+2.31*w,4,.61);
    float wisp=gauss((threads-.13*fil-.18)*20.);
    emission+=vec3(.213,.147,.094)*(.13+.57*phase+.41*shadow)*wisp*ring;
    emission*=exp(.58*fil)*(.95+.15*ring);
    vec3 warmth=mix(vec3(.114,.194,.35),vec3(.68,.312,.131),ramp(.23,.90,fineScale));
    float grainLight=(.56*ridges+.24*knots+.62*ridges*knots)*(.24+.63*phase+.64*shadow)*(.29+.71*ring);
    emission+=warmth*grainLight*dustAge*(.36+.76*leading);
    emission*=exp(dustAge*leading*(.68*forks+.71*thickness-.14));
    emission+=vec3(.032,.051,.094)*abs(forks)*ramp(.41,1.,abs(z))*leading*dustAge;
    // Colder material settles below the optically thin surface. Advect
    // each narrow sheet by the same shear as the coarser turbulent lanes.
    // The near face self-shadows. Exposed folds catch grazing starlight.
    if(fineTime>.0001&&r>.21){
      vec2 tang=q.xz/r;
      float tilt=sin(2.*ang+5.93*log(r+.07)-.42*kclock);
      float contour=ro+.0053*thickness+.0067*f+.0041*tilt;
      vec3 pleat=vec3(tang*(6.2+2.7*r),contour*73.2+spiral+.45*wave);
      float wind=f3(pleat*.47+vec3(.0,.0,.69*tilt));
      float scaleHeight=z-.61*wind-.22*tilt;
      vec3 coord=pleat+vec3(.6*tang.y,-.6*tang.x,.24)*wind;
      float fold=f3(coord*vec3(1.03,1.03,1.34)+.52*flow(coord*.61));
      float exposed=gauss((scaleHeight-.72-.33*fold)*3.65);
      float midplane=gauss((scaleHeight+.12)*2.57);
      float braid=fn(vec3(coord.xy*3.57,coord.z*2.17+1.82*fold+.23*z),3,.47);
      float ribbons=gauss(10.7*(fold+.14*braid-.043));
      float fringe=gauss(13.2*(braid+.31*fold+.12));
      float matter=ramp(.22,.66,r)*ramp(3.22,2.44,r)*fineTime;
      float rim=.48+1.12*ribbons+.73*fringe;
      float lit=(.35+.65*shadow)*(.21+.95*ring)*(.48+sat(.46+wind));
      float grains=matter*(exposed*(.23+2.41*rim)+midplane*.43)*lit;
      float dustTau=grains*.54/height;
      vec3 mineral=mix(vec3(.22,.36,.68),vec3(1.06,.52,.21),ramp(-.53,.59,wind+.68*tilt));
      float fleck=gauss((braid-.33)*14.)*ribbons;
      vec3 scatter=mineral*(.013+.074*rim+.29*fleck)*(.22+direct*.32+phase)*(.33+lit);
      float castShadow=ramp(.03,.41,fold+.27*braid);
      emission*=exp(matter*(.73*fold+.29*braid-.35*castShadow-.68*midplane));
      gas+=vec4(scatter*dustTau,dustTau);
    }
    // A cone from the illuminated skin toward the protostar intersects
    // the shadow of inner raised ridges. Differential winding shapes the
    // dark radial wakes. Keep this part outside the camera's time windows.
    if(tau>.001&&r>.21){
       float column=0.;
       vec2 U=p.xz/r;
       for(int j=0;j<5;j++){
          float dr=(r-.105)*(.027*exp2(float(j)));
          float rr=r-dr;
          float rrh=height-.031*dr;
          vec2 rayUV=rot(-kclock/pow(rr+.03,1.5))*U*rr;
          vec3 fromSource=vec3(rayUV.x,p.y*rr/r,rayUV.y);
          vec3 sideWind=flow(fromSource*3.);
          float spur=p.y*rr/r/rrh+.39*sideWind.y+.24*cos(ang*3.+11.*log(rr)-1.37*kclock);
          float orbitR=rr+.024*sin(ang*2.+7.*log(rr)-.55*kclock);
          float wakeSigma=.06+.48*gauss((orbitR-.34)/.115)+.72*gauss((orbitR-.72)/.086)
                     +.76*gauss((orbitR-1.105)/.132)+.74*gauss((orbitR-1.62)/.187)+.59*gauss((orbitR-2.09)/.24);
          float layerNoise=f3(fromSource*vec3(12.,29.,12.)+1.73*sideWind);
          column+=dr*exp(-abs(spur)*1.69+1.37*layerNoise)*wakeSigma/rrh;
       }
       vec3 shade=exp(-column*vec3(.32,.52,.79)*settling);
       float crust=gauss((z-1.09-.33*f)*2.7);
       float ca=dot(p/length(p),-rd);
       float scattering=.125/pow(max(.066,1.37-1.205*ca),1.5);
       vec3 exposedFace=vec3(1.27,.83,.41)*(.42+scattering)*(.096+.41*crust)*direct;
       vec3 skyFill=vec3(.020,.033,.057)*(.25+knots+crust)*leading;
       emission=emission*(.55+.59*shade)+skyFill+exposedFace*shade*(.069+.53*wisp+.29*knots);
       // Sheared dust streamers rising from denser rings. The vertical
       // gradient carries them right through the cloud's settling front.
       float tails=pow(sat(.37+.8*f-.63*thickness+.33*wave),2.6);
       float upper=gauss((abs(z)-1.47-.59*thickness)*2.);
       float streamer=leading*tails*upper*(.4+.6*ring);
       float streamerTau=settling*.24*streamer/height;
       gas+=vec4((vec3(.091,.14,.23)+exposedFace*shade)*streamerTau,streamerTau);
    }
    gas+=vec4(emission*tau,tau);
    }
    if(gas.w>.000001){
      float alpha=1.-exp(-stepSize*gas.w);
      L+=vis*alpha*gas.xyz/gas.w;
      vis*=1.-alpha;
      if(st<distTo)co=vis;
    }
    st+=stepSize;
 }
 if(hit<100.)bg=block;
 vec3 source=star*(.098+.49*co);
#ifdef FORMING
 source=mix(young*max(.1,co),source,a);
 if(filmTime<36.28){
    vec3 others[4]=vec3[4](vec3(-1.,.57,-.44),vec3(.88,.18,.14),vec3(-.36,.93,-1.),vec3(1.46,.43,-.61));
    for(int i=0;i<4;i++){
       vec3 alt=others[i];
       alt.xy=rot(-.38)*alt.xy;
       vec3 dir=normalize(alt/DUST_SCALE-eye);
       float hh=length(cross(dir,rd));
       L+=psf(vec2(hh,.0),.016+.003*float(i))*vec3(.464,.6885,.99)*vis*(.22+.74*gauss((phaseD-float(i)-1.)/.81))*(1.-E(34.17,36.28,filmTime));
    }
 }
#endif
 if(hit>distTo)L+=source;
 return mix(cosmos,L+vis*bg,fade);
}
