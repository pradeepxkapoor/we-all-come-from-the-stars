// A wind-driven sea at grazing incidence. Scene coordinates are metres.
// The wave field, photon paths and the moving port use one water surface.
#include "rays"
#include "swell"
uniform vec3 seaOrigin;
uniform mat3 seaBasis;
uniform float seaLens,swimClock;
uniform sampler2D creatures,bells;
const vec3 sunlight=normalize(vec3(-.38,.118,-.918));
const vec3 seaSun=vec3(1.45,1.02,.63);
const float seawater=1.334;
float phaseOcean(){return fract(filmTime*24.);}
float saltFresnel(float c,float eta){
 c=sat(c);
 float l=1.-eta*eta*(1.-c*c);
 if(l<=.0)return 1.;
 float ct=sqrt(l);
 float s=(eta*c-ct)/(eta*c+ct);
 float p=(c-eta*ct)/(c+eta*ct);
 return .5*(s*s+p*p);
}
// Air light at a low sun. One view of the cloud cover is reused for
// reflections, direct transmission from underwater and the visible sky.
vec3 seaSky(vec3 ray,float variance,bool diskVisible){
 float mu=sat(dot(sunlight,ray));
 float h=max(.0,ray.y);
 float scattering=exp(-h*5.5);
 vec3 atmosphere=mix(vec3(.026,.105,.248),vec3(.49,.219,.102),scattering);
 atmosphere+=vec3(.114,.136,.159)*gauss((h-.093)*5.4);
 vec3 p=vec3(ray.x,.22,ray.z)/(h+.16);
 p+=vec3(.013,.003,.012)*(t-50.);
 vec3 q=p*vec3(1.68,2.42,1.97)+vec3(.453,-2.19,4.);
 vec3 bend=.88*flow(q*.79);
 vec3 v=q+bend;
 float cl=fn(v,6,.576)+.25*fn(3.75*q+1.58*flow(q*2.),4,.61);
 float obsc=ramp(.017,.21,h);
 float density=cl-.098+.071*gauss((h-.18)*5.2)-.32*pow(mu,220.);
 float white=ramp(-.18,.27,density)*obsc;
 vec3 lamp=sunlight*vec3(.59,.63,.63);
 float towards=f5(v+.45*lamp);
 float shade=ramp(-.35,.41,density*.65+towards*.69);
 float fringe=gauss((density-.029)*7.2)*sat(.57-1.6*towards);
 vec3 cold=mix(vec3(.023,.061,.124),vec3(.098,.137,.168),scattering);
 vec3 warm=mix(vec3(.39,.366,.341),vec3(.58,.344,.203),scattering);
 vec3 clouds=mix(warm,cold,shade);
 clouds+=seaSun*(.12+.42*pow(mu,6.))*(fringe+.13*(1.-shade));
 vec3 skyLight=mix(atmosphere,clouds,white*.94);
 float cirrus=fn(vec3(p.x*2.4,p.z*11.,t*.087)+.8*bend,4,.59);
 skyLight+=vec3(.12,.102,.091)*obsc*ramp(.27,.77,cirrus)*(1.-white);
 float glow=.316*pow(mu,14.)+.441*pow(mu,74.)+.87*pow(mu,480.);
 float lightPath=1.-.91*white;
 skyLight+=vec3(1.32,.757,.297)*glow*lightPath;
 if(diskVisible){
    float k=1.+33000.*variance;
    float diskSun=44.*exp((mu-1.)*33000./k)/k;
    skyLight+=seaSun*(diskSun+2.1*exp(-1850.*(1.-mu)))*lightPath;
 }
 return mix(vec3(.002,.015,.032),skyLight,ramp(-.072,.019,ray.y));
}
float caustic3(vec3 q){
 vec3 v=q+vec3(.12*t,.1,-.36*t);
 vec3 w=flow(v*2.);
 float c=f3(v*4.3+.94*w);
 return gauss(c*15.)+.33*gauss(c*6.);
}
float seaAltitude(vec2 p,float range){
 float phase=phaseOcean();
 float h=seaBand(p,0,phase,0.).z;
 if(range<46.)h+=seaBand(p,1,phase,.0).z*ramp(46.,21.,range);
 if(range<6.5)h+=seaBand(p,2,phase,.0).z*ramp(6.5,3.2,range);
 if(range<1.15)h+=seaBand(p,3,phase,.0).z*ramp(1.15,.55,range);
 return h;
}
// Trace the same signed distance in either direction. Increasing the
// step with the ray footprint prevents coplanar paths stalling at grazes.
bool traceOcean(vec3 ro,vec3 ray,float side,out float d){
 d=.00043;
 if(ro.y*side>.96){
   if(ray.y*side>=-.00001)return false;
   d=(ro.y*side-.96)/(-side*ray.y);
 }
 float lo=0.;
 float farGate=side>0.?141.:31.;
 for(int i=0;i<124;i++){
   if(d>farGate)return false;
   vec3 hit=ro+ray*d;
   if(hit.y*side>.96&&ray.y*side>.0)return false;
   float h=side*(hit.y-seaAltitude(hit.xz,d));
   if(h<=.0){
      for(int n=0;n<8;n++){
          float mid=.5*(d+lo);
          vec3 p=ro+ray*mid;
          if(side*(p.y-seaAltitude(p.xz,mid))>.0)lo=mid;else d=mid;
      }
      return true;
   }
   lo=d;
   d+=max(.00015+.00231*d,h*(1.045-.39*abs(ray.y))+.00124*d);
 }
 return false;
}
// Wave masking of direct light. Near contacts are resolved by tracing
// the vertical separation from six successively larger tangent patches.
float seaVisibility(vec3 p,float range){
 float blocked=.0;
 float l=.064+.004*min(range,17.);
 for(int i=0;i<8;i++){
    vec3 v=p+l*sunlight;
    float other=seaAltitude(v.xz,range+l);
    float slope=(other-v.y-.004)/l;
    blocked=max(blocked,ramp(-.049,.116,slope));
    l*=1.93;
 }
 return 1.-.95*blocked;
}
struct WaterSurface{
 vec3 N;
 float variance;
 float compressed;
 float crest;
 float spread;
 float shade;
 vec2 material;
 vec2 faceSlope;
 float crush;
};
WaterSurface resolveOcean(vec3 p,vec3 ray,float d,float side){
 WaterSurface s;
 float f=phaseOcean();
 vec4 G=seaBand(p.xz,0,f,.0);
 float incidence=sat(abs(dot(normalize(vec3(-G.x,1.,-G.y)),ray)));
 float pixel=d/(R.y*max(.079,incidence));
 pixel+=.00074*gauss(d*7.);
 float L=log2(max(.001,pixel*float(textureSize(seaBands,0).x)*.62));
 vec4 A=seaBand(p.xz,0,f,max(.0,L-5.58));
 vec4 B=seaBand(p.xz,1,f,max(.0,L-2.76));
 vec2 uv=p.xz-.009*(G.xy+B.xy);
 vec4 C=seaBand(uv,2,f,max(.0,L-.25));
 vec4 D=seaBand(uv-.0016*C.xy,3,f,max(.0,L+2.43));
 float lee=ramp(-.28,.19,f3(vec3(p.xz*.52,t*.23)));
 float breeze=.67+.36*lee;
 if(side>.0)breeze+=.17+.22*ramp(.02,.36,A.w+.45*B.w);
 vec2 slope=A.xy+B.xy+breeze*(C.xy+D.xy);
 vec3 N=normalize(vec3(-slope.x,1.,-slope.y))*side;
 // Resolve small facets facing away at a silhouette against their
 // geometric parent. The source-facing slope spectrum remains intact.
 float wrong=max(.0,dot(N,ray)+.012);
 s.N=normalize(N-1.09*ray*wrong);
 s.variance=.000148+.00076*ramp(.001,.019,pixel)+.00257*ramp(.011,.128,pixel);
 s.variance+=.00466*ramp(.092,.642,pixel);
 s.compressed=A.w+.94*B.w+.59*C.w;
 s.crest=ramp(.018,.365,p.y+.12*A.w);
 s.spread=pixel;
 s.shade=seaVisibility(p,d);
 // A short drift along the face follows the wave orbit. The wind
 // transports foam more slowly than the moving pressure maximum.
 vec4 orbit=seaBand(p.xz,0,f,2.02);
 s.material=p.xz-.483*orbit.xy-.041*B.xy-vec2(.053,.099)*(t-51.14);
 s.faceSlope=G.xy+.42*B.xy;
 s.crush=G.w+.56*B.w;
 return s;
}
// Distance to the walls of a disordered population of foam cells.
float cellWall(vec2 q,float blur){
 vec2 b=floor(q),x=fract(q);
 vec2 nearDist=vec2(7.);
 for(int i=-1;i<=1;i++)for(int j=-1;j<=1;j++){
   vec2 k=vec2(i,j);
   vec2 v=k+.11+.78*hash33(vec3(b+k,5.37)).xy-x;
   float m=dot(v,v);
   nearDist=vec2(min(nearDist.x,m),min(nearDist.y,max(nearDist.x,m)));
 }
 vec2 r=sqrt(nearDist);
 float w=.066+.47*blur;
 return gauss((r.y-r.x)/w)*.066/w+.15*ramp(.06,.62,blur);
}
// Aeration starts near high horizontal compression. As the water peels
// down the face a wider, slower trail of old foam stays in its wake.
float whitecaps(WaterSurface s,vec3 hit){
 float line=s.compressed+.093*s.crest;
 float broad=ramp(.19,.491,line)*ramp(-.157,.192,hit.y);
 float trail=0.;
 if(hit.y>-.148&&s.spread<.17){
    vec2 shear=flow(vec3(s.material*3.31,t*.31)).xy*vec2(.084,.1);
    vec2 loc=hit.xz+shear;
    vec4 oldA=seaBand(loc+vec2(.068,.193),0,phaseOcean(),1.);
    vec4 oldB=seaBand(loc+vec2(.173,.431),0,phaseOcean(),1.);
    float vel=ramp(-.031,.294,s.faceSlope.y-.36*s.faceSlope.x);
    trail=ramp(.19,.359,oldA.w+.49*oldB.w)*(.24+.76*vel);
    trail*=ramp(.17,.069,s.spread)*ramp(-.148,.066,hit.y);
 }
 broad=max(broad,.61*trail);
 if(broad<.0005)return .0;
 vec3 adv=vec3(s.material*vec2(1.,1.6),.23*t);
 vec3 thread=flow(adv*6.58);
 vec2 grist=s.material+thread.xy*.018;
 float clot=f5(vec3(grist*15.6,t*.41)+1.43*flow(adv*10.53));
 float fringe=fn(vec3(grist*58.3,.76*t)+.85*thread,4,.64);
 float lace=.38;
 if(s.spread<.026){
   float a=cellWall(grist*17.,s.spread*17.);
   float b=cellWall(grist*81.,s.spread*81.);
   lace=mix(.81*a+.89*b,.38,ramp(.006,.026,s.spread));
 }
 float vein=f3(vec3(grist*vec2(11.,27.),t*.22)+thread);
 float airy=ramp(-.227,.174,clot-.184+.52*fringe+.24*broad+.4*vein);
 float oceanPatch=ramp(.04,.81,broad+.62*clot+.15*fringe);
 float foam=broad*(.093+.837*airy)*(.102+1.24*lace+.47*oceanPatch);
 foam+=.35*gauss((line+.053*fringe-.33)*25.)*broad*airy;
 foam+=.32*trail*gauss((clot+.29*vein)*13.)*(.34+lace);
 return sat(foam);
}
// A microfacet integral for the unresolved portion of the solar image.
// The variance transferred from each band broadens the lobe at distance.
float sunMicrofacet(vec3 V,vec3 N,float var){
 float nv=sat(dot(N,V)),nl=sat(dot(N,sunlight));
 if(nv<.00001||nl<.00001)return .0;
 vec3 halfDir=normalize(V+sunlight);
 float nh=max(.03,dot(N,halfDir));
 float m2=max(.0,1.-nh*nh)/(nh*nh);
 float inv=.5/var;
 float D=inv*(.83*exp(-m2*inv)+.17*.247*exp(-m2*inv*.247))/(PI*pow(nh,4.));
 float G=2./(sqrt(1.+2.*var*max(.0,1./(nv*nv)-1.))+sqrt(1.+2.*var*max(.0,1./(nl*nl)-1.)));
 float F=saltFresnel(sat(dot(V,halfDir)),1./seawater);
 return .057*D*G*F/(4.*max(.022,nv));
}
vec3 seaRadiance(vec3 hit,vec3 ray,float d,WaterSurface s){
 vec3 N=s.N;
 float incidence=sat(-dot(ray,N));
 vec3 r=reflect(ray,N);
 float F=saltFresnel(incidence,1./seawater);
 vec3 reflected=seaSky(r,s.variance,false);
 float sun=pow(sat(dot(ray,sunlight)),7.);
 float glitter=sunMicrofacet(-ray,N,s.variance);
 float slope=dot(sunlight,N);
 float wrap=.12+.88*sat(.43+1.18*slope);
 float veil=pow(sat(hit.y*1.77+.44),1.62);
 // Look through the near face towards the far face along the internal
 // light direction. Red falls off first along a long path through water.
 vec3 diveRay=refract(ray,N,1./seawater);
 vec3 immersed=hit+diveRay*.23;
 vec3 rise=normalize(vec3(-.283,.672,-.685));
 float skin=max(.008,seaAltitude(immersed.xz+rise.xz*.44,d)-immersed.y);
 vec3 transmit=exp(-vec3(6.13,2.11,1.82)*skin);
 float back=pow(sat(-slope+.24),.72)*(.22+.87*sun);
 float skim=veil*(.22+.78*back)*(.56+.44*s.shade);
 vec3 water=mix(vec3(.0013,.0134,.033),vec3(.0048,.071,.091),veil);
 water+=vec3(.011,.366,.327)*transmit*skim;
 water+=vec3(.007,.07,.052)*s.crest*sat(.19+.9*s.compressed)*(.38+sun);
 // Follow the refracted sight line to two different depths in the
 // aerated leading edge. Use the same slope and compression texture as
 // the specular water. A changing view then changes the optical thickness
 // and reveals filaments at different depths behind the surface.
 float crest=veil*ramp(.015,.31,s.crush-.24*s.faceSlope.y+.09);
 if(crest>.003&&d<24.){
   vec2 wind=vec2(.37,.899);
   vec3 sub=hit+diveRay*.118;
   vec2 wake=sub.xz-.125*wind;
   vec4 ridge=seaBand(wake,0,phaseOcean(),1.);
   vec4 shortWave=seaBand(wake,1,phaseOcean(),.51);
   float crestAir=ramp(.055,.305,ridge.w+.39*shortWave.w);
   float thickness=clamp(ridge.z-sub.y,.018,.39);
   vec3 scatter=exp(-vec3(8.3,3.21,2.27)*thickness);
   vec2 contact=s.material+diveRay.xz*.136;
   vec3 adv=vec3(contact*vec2(3.6,6.9),.22*t)-vec3(wind,0.)*(t-51.14)*.37;
   vec3 curl=flow(adv)+.42*flow(adv*3.);
   vec3 phase=adv+1.01*curl;
   float plume=fn(phase,5,.58);
   float fold=f3(3.6*phase+1.16*curl);
   float streamer=gauss(13.6*(plume+.17*fold+.056));
   float dense=ramp(-.135,.47,plume+.52*fold);
   float air=crest*crestAir*(.049+.78*dense+.27*streamer);
   float lensing=dot(s.faceSlope-.5*shortWave.xy,wind);
   float ring=gauss(17.2*(lensing+.201+.046*fold));
   float farShade=.37+.63*ramp(-.31,.33,ridge.y+.52*shortWave.y);
   water*=1.+crest*(-.19+.34*ramp(-.35,.29,fold+.15*plume));
   water+=vec3(.098,.412,.359)*scatter*air*(.32+sun)*(.25+.69*farShade);
   water+=vec3(.031,.114,.108)*ring*crest*scatter*(.48+.72*sun);
   water+=vec3(.007,.030,.036)*dense*crestAir*crest;
 }
 vec3 col=mix(water,reflected,F);
 col+=seaSun*(15.*glitter/(15.+glitter))*s.shade;
 // The glancing part of the sky catches fine facets on the dark face.
 float glancing=gauss((r.y-.024)*18.)*(.38+sun);
 col+=vec3(.31,.224,.167)*glancing*F;
 float foam=whitecaps(s,hit);
 vec3 sprayLight=vec3(.117,.181,.225)+vec3(.95,.724,.491)*wrap*s.shade;
 sprayLight+=vec3(.121,.139,.122)*(.44+.97*sun)*crest;
 col=mix(col,sprayLight,foam);
 float fog=1.-exp(-d*.0126);
 fog=max(fog,ramp(63.,135.,d));
 return mix(col,seaSky(ray,.0016,false),fog);
}
// A plume of entrained air under the breaking face. Air pockets are
// flattened with size and use the water-to-air critical angle. Bright
// caps travel along the sphere rather than over a billboard texture.
vec3 spume(vec3 base,vec3 eye,vec3 d,vec3 towardSun,float dist,float tick){
 if(tick<47.10||tick>49.39||d.z>-.026)return base;
 float now=tick-47.32;
 float amount=E(47.15,47.44,tick)*(1.-E(48.09,49.31,tick));
 // Layers run from back to front. Different depths have independent
 // ascent speeds, defocus and turbulent advection through the trough.
 for(int j=18;j>=0;j--){
   float l=float(j);
   vec3 layer=hash33(vec3(3.13,12.4,l));
   float z=-.46-.128*l+.096*now-.053*layer.z;
   float r=(z-eye.z)/d.z;
   if(r<=.023||r>=min(dist,3.86))continue;
   vec3 p=eye+r*d;
   float drop=(.568+.157*layer.x)*E(.012,.797,now);
   float rate=.086+.24*layer.y;
   float freq=7.15+30.6*layer.x;
   vec2 motion=vec2(.11,rate)*now-vec2(.04,1.)*drop;
   vec2 uv=(p.xy-motion+.055*flow(3.4*p+.47*now).xy)*freq;
   vec2 b=floor(uv);
   vec3 id=hash33(vec3(b,l+.287));
   if(id.x<.29)continue;
   vec2 o=(fract(uv)-.21-id.yz*.58);
   float radius=(.022+.138*pow(id.x,8.))*(1.+.082*sin(22.*now+17.1*id.z));
   float blur=(.00185*abs(r-.83)+.54*r/R.y)*freq;
   float w=radius+blur;
   vec2 v=o/w;
   v.y*=1.035+.29*radius/.133+.057*sin(14.54*now+11.*id.x);
   float edge=dot(v,v);
   if(edge>1.43)continue;
   float band=p.y+.11+.081*l-.038*l*layer.x+.71*drop-.075*now+.209*sin(3.3*p.x+2.16*z+1.34*now);
   float oceanPatch=gauss(band*2.67)*ramp(.08,-.18,p.y);
   oceanPatch*=ramp(-.27,.22,f3(vec3(p.x*2.93,z*2.1,now*.25))+.18);
   float alpha=amount*oceanPatch*sq(radius/w)*ramp(.013,.28,r)*ramp(1.16,.69,edge);
   vec3 N=normalize(vec3(v,sqrt(max(.0003,1.-edge))));
   float Fr=saltFresnel(N.z,seawater);
   vec3 reflected=reflect(-vec3(.0,.0,1.),N);
   float highlight=pow(sat(dot(reflected,towardSun)),9.);
   float rim=gauss((sqrt(edge)-.756)/(.052+.41*blur));
   float cap=gauss(length(v-vec2(-.246,.482))/.184);
   float bead=gauss(length(v-vec2(.163,-.639))/.227);
   float energy=.38+.62*min(2.1,waveLight(p));
   vec3 body=mix(.78*base,vec3(.004,.019,.043)*(1.+3.*max(.0,reflected.y)),Fr);
   body+=energy*(vec3(.063,.127,.155)*rim+vec3(.79,.98,1.12)*cap+vec3(.15,.33,.49)*bead);
   body+=vec3(.068,.18,.21)*highlight;
   base=mix(base,body,alpha);
 }
 return base;
}
// Wind-blown droplets. Track only the short arcing paths above compressed
// parts of the free surface, then let their visibility end at re-entry.
vec3 wakeAir(vec3 col,vec3 ro,vec3 ray,float end){
 if(filmTime<46.24||filmTime>47.61||ray.z>-.05)return col;
 float strength=E(46.24,46.93,filmTime)*(1.-E(47.33,47.61,filmTime));
 float now=filmTime-47.32;
 for(int i=0;i<11;i++){
   float l=float(i);
   float z=-.54-.273*l+.344*now;
   float m=(z-ro.z)/ray.z;
   if(m<=.024||m>=min(end,5.7))continue;
   vec3 hit=ro+m*ray;
   if(hit.y<-.041||hit.y>.766)continue;
   float freq=16.+2.18*l;
   vec2 b=vec2(hit.x-.213*now,hit.y-.183*now)*freq;
   vec3 seed=hash33(vec3(floor(b),l+.71));
   if(seed.z<.56)continue;
   vec2 v=fract(b)-.163-.674*seed.xy;
   float radius=.014+.033*seed.x*seed.x;
   float blur=(.00069*abs(m-1.35)+.64*m/R.y)*freq;
   float rr=length(v*vec2(1.,.835))/(radius+blur);
   if(rr>1.89)continue;
   vec4 oceanPatch=seaBand(hit.xz,0,phaseOcean(),0.);
   float h=hit.y-oceanPatch.z;
   float mask=gauss((h-.042)/.129)*ramp(-.02,.031,h)*ramp(.063,.237,oceanPatch.w);
   float w=mask*strength*sq(radius/(radius+blur))*ramp(.01,.26,m);
   col*=1.-.43*w*gauss(rr*1.14);
   float rim=.20+.82*max(.0,dot(ray,sunlight));
   col+=w*rim*(gauss((rr-.77)*5.)*.62+1.01*gauss(rr*1.77))*seaSun;
 }
 return col;
}
vec3 scene(vec2 xy){
 float a=t-49.28;
 float timePort=filmTime-47.32;
 // Continue leveling out under the cloud base. This begins before
 // the first sliver of sea so the horizon is already traveling.
 float dive=E(-1.97,-.17,timePort);
 float under=E(.02,1.61,timePort);
 float roll=.137-.127*dive-.143*under;
 vec2 v=rot(roll)*xy;
 float pitch=-.273+.244*dive+.44*under;
 vec3 ray=normalize(vec3(v,-.998));
 ray.yz=rot(pitch)*ray.yz;
 float follow=E(.041,.82,swimClock);
 vec3 ro=vec3(.49+.209*timePort,0.,-.25-1.37*timePort);
 float swellAtPort=seaAltitude(ro.xz,0.);
 float approach=.292-.17*timePort+.39*sq(max(.0,-.23-timePort));
 float skyExit=1.-E(-1.64,-.85,timePort);
 ro.z+=.33*skyExit;
 approach+=.146*skyExit;
 // Follow the main wave over the front glass. The port covers a real
 // footprint and the signal on each ray changes when the crest reaches it.
 // Ease across the front face without steering upwards to meet each
 // capillary. Couple to the orbit only as the port enters the trough.
 float cradle=E(.012,.117,timePort);
 ro.y=mix(approach-.004*E(-.181,.001,timePort),swellAtPort-.782*timePort,cradle);
 ro=mix(ro,seaOrigin,follow);
 ray=normalize(mix(ray,seaBasis*normalize(vec3(xy,seaLens)),follow));
 float wet=E(-.677,-.129,timePort)*(1.-E(.134,.451,timePort));
 vec2 glass=.236*v*wet;
 ro.xy+=glass;
 ro.z+=.021*dot(v,v)*wet;
 vec2 iris=aperture()*(.00086+.00052*wet)*(1.-follow);
 ro.xy+=iris;
 ray=normalize(ray-vec3(iris/(.72+1.68*(1.-wet)),0.));
 float surface=seaAltitude(ro.xz,.0);
 float height=ro.y-surface;
 float bend=.0;
 if(wet>.0){
    // A small meniscus around the port refracts adjacent sub-pixel rays.
    float edge=.004*f5(vec3(11.6*v.x,3.2*v.y,6.31*timePort));
    edge+=.009*f3(vec3(v.x*2.21,v.y*1.2,4.63*timePort));
    edge*=wet;
    height+=edge; ro.y+=edge;
    bend=wet*gauss(height/.0094);
    ray.y-=.063*bend*height/.0057;
    ray.x+=.012*edge*bend/.009;
    ray=normalize(ray);
 }
 float face=height>=0.?1.:-1.;
 // The column of air pulled down by the crest diffuses rays sent back
 // toward the surface. Integrate a narrow cone through that column only,
 // keeping the animals and suspended air on the original camera rays.
 vec3 clearRay=ray;
 if(face<.0&&timePort<1.13&&timePort>.01&&ray.y<.655){
    float wash=E(.01,.234,timePort)*(1.-E(.673,1.13,timePort));
    wash*=1.-ramp(.446,.655,ray.y);
    float eddy=f3((ro+ray*.78)*vec3(2.8,4.3,2.9)+timePort*.31);
    wash*=.81+.42*ramp(-.23,.34,eddy);
    vec2 root=floor(gl_FragCoord.xy);
    vec2 u=2.*fract(lensJ.yx+vec2(hash12(root+2.13),hash12(root.yx+.57)))-1.;
    vec2 spread=sign(u)*(1.-sqrt(1.-abs(u)));
    ray.xy+=vec2(.017,.043)*spread*wash;
    ray=normalize(ray);
 }
 float d=.0;
 bool found=traceOcean(ro,ray,face,d);
 vec3 hit=ro+ray*d;
 if(height>=.0){
   vec3 colour;
   if(!found)colour=seaSky(ray,0.,true);
   else{
      WaterSurface oceanPatch=resolveOcean(hit,ray,d,face);
      colour=seaRadiance(hit,ray,d,oceanPatch);
   }
   colour=wakeAir(colour,ro,ray,found?d:6.);
   return colour*(1.-.36*bend)+vec3(.041,.032,.023)*bend;
 }
 vec3 colour=vec3(.0012,.012,.036);
 float reflectedLength=.0;
 vec3 returnDir=ray;
 if(found){
   WaterSurface oceanPatch=resolveOcean(hit,ray,d,face);
   vec3 nw=oceanPatch.N;
   float c=sat(-dot(nw,ray));
   vec3 reflected=reflect(ray,nw);
   vec3 trans=refract(ray,nw,seawater);
   float F=saltFresnel(c,seawater);
   float lift=caustic3(hit+.57*reflected);
   float crest=oceanPatch.crest;

   float halo=pow(sat(dot(reflected,normalize(vec3(-.177,-.52,-.826)))),7.);
   float thin=.22+crest*.77+.32*lift;
   colour=vec3(.0017,.022,.051)+vec3(.004,.055,.064)*lift*oceanPatch.shade;
   colour+=vec3(.004,.073,.081)*thin*(.57+.44*oceanPatch.shade)*(.32+halo);
   if(dot(trans,trans)>.1){
      vec3 direct=seaSky(trans,oceanPatch.variance,true)*vec3(.47,.86,1.);
      float mu=sat(dot(trans,sunlight));
      direct+=vec3(.085,.206,.211)*pow(mu,11.);
      colour=mix(direct,colour,F);
   }
   // At a grazing hit the ray remains in water. Trace the reflected
   // path to the next visible trough. Carry its optical length into
   // the volume integration so the water does not stop at a tangent.
   vec3 coarse=normalize(vec3(oceanPatch.faceSlope.x,-1.,oceanPatch.faceSlope.y));
   float grazing=1.-ramp(.061,.372,abs(dot(coarse,ray)));
   grazing*=F*ramp(12.,6.,d);
   if(grazing>.007){
      float rnd=rng();
      vec3 next=hit+coarse*(.006+.074*rnd);
      vec3 bounce=normalize(mix(ray,reflect(ray,coarse),.27+.43*rnd));
      returnDir=bounce;
      float nextD=.0;
      bool second=traceOcean(next,bounce,-1.,nextD);
      if(!second)nextD=16.;
      reflectedLength=grazing*min(nextD,16.);
      float atten=.51*(1.-exp(-3.7*reflectedLength));
      vec3 underLight=vec3(.0022,.035,.066)+vec3(.003,.064,.079)*halo;
      colour=mix(colour,underLight,atten);
   }
   // An aerated crest scatters low sunlight before the direct sun enters
   // Snell's window. Compression shapes the drifting flecks on its back.
   float plume=ramp(-.01,.352,oceanPatch.crush+.13*oceanPatch.crest)*ramp(4.6,.23,d);
   if(plume>.0001){
      vec3 droplet=vec3(oceanPatch.material*4.7,t*.31);
      vec3 drift=flow(droplet);
      float body=ramp(-.41,.59,f5(droplet+drift)+.27*f3(4.8*droplet));
      float ambient=.31+.69*oceanPatch.shade;
      colour+=vec3(.015,.071,.082)*ambient*plume*(.26+body)*(.46+.92*halo);
   }
   float foam=whitecaps(oceanPatch,hit);
   colour=mix(colour,vec3(.036,.143,.181)+vec3(.14,.23,.18)*oceanPatch.shade,.84*foam);
   colour+=vec3(.327,.617,.653)*pow(sat(dot(ray,normalize(vec3(-.278,.67,-.685)))),107.)*follow;
   colour=colour*(1.-.28*bend)+vec3(.01,.035,.041)*bend;
 }
 ray=clearRay;
 float dist=found?d+reflectedLength:24.;
 float youth=E(.32,1.09,swimClock)*(1.-E(5.04,6.18,swimClock));
 vec4 sealife=vec4(0);
 if(youth>.0)sealife=texelFetch(creatures,ivec2(gl_FragCoord.xy),0);
 bool object=sealife.a>.031&&sealife.a<(found?d:24.);
 float art=object?youth:0.;
 float end=object?sealife.a:dist;
 // In-water radiance. The path length ends on the animal, free surface
 // or far field. Blue and red light travel different effective lengths.
 float horizon=ramp(-.48,.65,ray.y);
 float submerged=E(.11,1.35,swimClock);
 vec3 inside=mix(vec3(.00055,.009,.028),vec3(.0013,.023,.052),horizon);
 inside=mix(inside,inside*vec3(.61,.73,.85),submerged);
 vec3 saline=mix(vec3(.76,.267,.213),vec3(.31,.142,.105),E(.24,1.51,swimClock));
 colour=mix(inside,colour,exp(-dist*saline));
 vec3 animal=mix(inside,sealife.rgb,exp(-end*vec3(.233,.115,.082)));
 colour=mix(colour,animal,art);dist=mix(dist,end,art);
 vec3 snell=normalize(vec3(-.278,.67,-.685));
 float mu=sat(dot(ray,snell));
 // Single scatter. March the actual refracted solar field. Areas behind
 // fins and wings remain visible in blue skylight while losing direct sun.
 float stepAlong=min(9.6,dist)/48.;
 float first=rng();
 vec3 beam=vec3(0.);
 for(int i=0;i<48;i++){
    float m=stepAlong*(float(i)+first);
    vec3 p=ro+ray*m;
    if(reflectedLength>.0)p+=max(0.,m-d)*(returnDir-ray);
    float down=max(0.,-p.y);
    float flux=waveLight(p);
    float transmission=solarVisibility(p,.015+.009*down);
    float narrow=min(4.48,flux);
    float shaft=(.063+.87*narrow)*(.086+.914*transmission);
    float veil=.91+.15*f3(1.08*p+vec3(.06,.09,.032)*swimClock);
    vec3 T=exp(-vec3(.47,.258,.21)*down-vec3(.43,.246,.203)*m);
    beam+=T*(veil*stepAlong*shaft);
 }
 float phase=.196+.89*sq(mu)+.37*pow(mu,8.);
 colour+=vec3(.040,.079,.091)*beam*phase;
 // Refracted aureole narrows about the true below-surface light direction.
 // Attenuate rather than painting over foreground silhouettes.
 float skyMask=(1.-.85*art)*(.51+.49*min(1.,beam.g));
 colour+=skyMask*vec3(.021,.054,.071)*pow(mu,8.);
 colour+=skyMask*vec3(.45,.88,1.02)*(pow(mu,165.)*.34+.032*pow(mu,29.))*(1.-art);
 colour=spume(colour,ro,ray,snell,dist,filmTime);
 // Small neutrally buoyant aggregates in moving, streaked water.
 for(int idx=0;idx<15;idx++){
   float level=float(idx);
   float depth=.52+.35*level;
   if(depth>dist)break;
   vec3 p=ro+ray*depth+vec3(.047,-.064,.031)*swimClock;
   float h=fn(p*7.+flow(p*1.3),3,.53);
   float spec=pow(sat((h-.49)*2.19),7.);
   colour+=vec3(.062,.149,.188)*spec*exp(-depth*.31)*(.16+1.42*mu*mu)*follow;
 }
 // Parallax in the thin illuminated veil of plankton. Each plane is
 // world-locked and contains a different stratified sheet of suspended life.
 if(swimClock>3.55){
    float show=E(3.55,4.79,swimClock);
    float seaAge=swimClock;
    vec3 flecks=vec3(0.);
    for(int ii=0;ii<42;ii++){
       float layer=float(ii);
       float z=-6.13-.237*layer-.065*seaAge;
       float dep=(z-ro.z)/min(-.002,ray.z);
       if(dep<.045||dep>dist)continue;
       vec3 pt=ro+dep*ray;
       vec2 q=pt.xy+vec2(-.11,-.097)*seaAge+.067*flow(pt*1.91+.128*seaAge).xy;
       float freq=2.31;
       if(ii%3==0)freq=4.22;
       vec2 cell=floor(q*freq);
       vec3 rnd=hash33(vec3(cell,layer+3.65));
       if(rnd.z<.34)continue;
       vec2 p=(fract(q*freq)-.12-.76*rnd.xy)/freq;
       p=rot(rnd.z*22.+seaAge*.27)*p;
       float size=.00054+.0025*pow(rnd.x,5.)+.0014*rnd.y;
       float focal=max(.1,10.10+ro.z);
       float blur=.00155*abs(dep-focal)/max(.27,focal)+.00052*dep;
       float w=size+blur;
       float rr=length(p*vec2(1.,.45+.71*rnd.y))/w;
       if(rr>4.)continue;
       float amp=gauss(rr)+.062*gauss(rr*.35)+.21*gauss((rr-.73)*13.);
       float wave=gauss((seaAge-5.25-.26*p.x-.27*pt.x-.18*(pt.z+10.))/.49);
       float caustic=.16+.55*min(2.4,waveLight(pt));
       vec3 tint=mix(vec3(.029,.069,.094),vec3(.14,1.10,1.17),wave*rnd.x);
       flecks+=amp*tint*(size*size/(w*w))*(.34+.58*caustic)*exp(-dep*.16);
    }
    colour+=show*flecks;
 }
 // Small, sparse, buoyant air lenses near the foot of the wave.
 // Decouple size from location and vary rise speed with radius.
 if(swimClock<4.45){
 for(int i=0;i<104;i++){
   vec3 s=hash33(vec3(float(i),5.27,92.6));
   vec3 seed=hash33(vec3(7.721,float(i),26.34));
   float radius=.0017+.0082*pow(seed.x,3.47);
   float rise=.11+radius*18.;
   vec3 pos=(s-.5)*vec3(4.02,4.8,4.39)+vec3(.63,-1.99+rise*(a-2.4),-3.89);
   pos.x+=.082*sin(float(i)+1.61*a)+.061*a;
   pos.z+=.044*cos(float(i)*2.4+1.86*a);
   vec3 o=pos-ro;
   float z=dot(o,ray);
   if(z<.04||z>dist||pos.y>.012)continue;
   float blur=.0015*abs(z-1.66)+.41*z/R.y;
   float w=radius+blur;
   vec3 e=ray*z-o;e.y*=1.+.28*seed.x;
   float rr=length(e)/w;
   if(rr>1.25)continue;
   float bubble=gauss((rr-.824)/(.077+.36*blur/w));
   vec3 n=e/max(.00001,length(e));
   float spec=pow(sat(dot(n,snell)),8.);
   float transparency=E(-.016,.47,swimClock)*(1.-E(2.8,4.44,swimClock))*sq(radius/w)
                      *ramp(.047,.45,z)*ramp(0.,-.21,pos.y);
   vec3 rim=vec3(.26,.67,.85)*bubble*(.14+.83*spec);
   colour=colour*(1.-.27*transparency*gauss((rr-.53)*4.7))+transparency*rim;
 }
 }
 if(swimClock>3.31){
    vec4 optical=texelFetch(bells,ivec2(gl_FragCoord.xy),0);
    float through=exp(-optical.w);
    float L=E(4.11,6.2,swimClock);
    vec3 waterShade=mix(colour,vec3(.0005,.004,.008)+colour*vec3(.19,.47,.61),L);
    float glow=.674+.129*E(4.96,7.38,swimClock);
    colour=waterShade*through+glow*optical.rgb*(1.-through)/max(.00001,optical.w);
 }
 return colour;
}
