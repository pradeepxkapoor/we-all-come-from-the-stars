// Eye of the observer. Coordinates are iris radii on the coronal plane.
// The left and right wet surfaces are different spheres. Project the
// photographed diffuse layer over a sculpted brow, cheek and nasal bridge.
#include "visitor"
float faceZ(vec2 q){
 float x=min(abs(q.x),abs(q.x-11.58));
 float z=.54*exp(-.48*sq(q.y-2.70)-.048*x*x);
 z+=.26*exp(-.46*sq(q.y+2.35)-.062*x*x);
 z-=.20*exp(-.47*q.y*q.y-.19*x*x);
 z+=1.82*exp(-.23*sq(q.x-5.56))*ramp(3.8,-4.8,q.y);
 z+=.39*exp(-.39*sq(q.x-5.56)-.098*sq(q.y));
 z-=.024*sq(max(abs(q.x-5.7)-5.62,0.));
 z+=.28*gauss(length(vec2(x,q.y))*.81);
 return z;
}
vec3 irisPattern(vec2 rho,vec2 ray,float sphincter,float closeup){
  float rad=max(1.e-6,length(rho));
  float angle=atan(rho.y,rho.x);
  float phase=.031*sin(angle*13.+.4)+.041*sin(angle*36.);
  float z=rad+.007*phase;
  float rp=mix(.292*z/sphincter,.292+(z-sphincter)*.708/(1.-sphincter),step(sphincter,z));
  vec2 b=rho*(rp/rad);
  vec2 uv=vec2(.501,.491)+vec2(.383,-.385)*b;
  // Several depths of iris crypts. The pupil and base of the iris
  // stay fixed while the radial stromal fibres compress.
  vec3 low=texture(plateB,uv).rgb;
  float dep=.009+.017*low.g;
  vec2 h=ray*vec2(-1,1);
  vec3 l=texture(plateB,uv+.35*dep*h).rgb;
  vec3 deep=texture(plateB,uv-.23*dep*h).rgb;
  float upper=ramp(.27,.78,l.g);
  vec3 alb=mix(deep,l,upper);
  vec3 dir=vec3(normalize(b+1.e-6)*vec2(48.,48.),rad*2.4);
  float fibres=fn(dir*1.74+flow(dir*.099)*.83,5,.49);
  float grooves=fn(dir*6.4+.39*rad,4,.56);
  float braid=gauss((fibres+.22*grooves)*15.);
  float rim=gauss((rad-sphincter-.037-.018*grooves)/.021);
  float crest=gauss((rad-sphincter-.196-.049*fibres)*9.2);
  vec3 pigment=pow(max(vec3(0.),.86*alb+.14*low),vec3(2.39))*vec3(.294,.437,.54);
  pigment*=exp((.22*grooves+.24*fibres)*closeup);
  pigment+=vec3(.088,.042,.009)*(.40+1.47*braid+.45*grooves)*crest*alb.r;
  pigment+=vec3(.011,.031,.053)*rim*(.39+1.84*braid);
  float mip=max(.0,log2(max(1.,.056*R.y/73.))*1.4);
  vec3 shadowed=irisDepth(pigment,uv,normalize(rho+1.e-6),rad,sphincter,mip,ray);
  return shadowed*(.41+.69*ramp(.993,.77,rad));
}
vec3 windowAt(vec2 xy){
 float T=filmTime;
 float outMove=E(.12,2.66,T);
 float inMove=E(2.65,5.80,T);
 float filling=E(4.68,6.82,T);
 float breath=sin(T*2.1-.2);
 float broad=outMove*(1.-inMove);
 float scale=exp(log(1.94)+1.98*outMove-2.16*inMove-2.26*filling+.035*breath);
 float yaw=.245*(1.-outMove)-.091*inMove+.048*sin(1.64*T);
 float roll=mix(-.081,.024,outMove)-.064*inMove+.392*filling;
 vec2 spot=vec2(.002,-.008)+vec2(5.63,-.96)*pow(broad,1.38);
 spot+=vec2(-.085+.096*sin(1.92*T),.078*breath)*(1.-filling);
 vec2 aux=rot(roll)*xy*scale;
 float quiver=.0027*(sin(14.1*T)+.6*cos(24.2*T));
 vec2 gaze=vec2(.027,-.029)+vec2(.051,.069)*E(.73,.91,T)
     +vec2(-.089,.024)*E(2.06,2.29,T)+vec2(.048,-.056)*E(3.46,3.62,T)
     +vec2(-.012,.026)*E(4.38,4.49,T)+vec2(quiver,.0024*sin(T*12.37));
 float narrowing=gauss((T-2.81)/.313);
 spot+=gaze*E(4.16,5.59,T);
 float distance=4.71+1.39*scale;
 vec3 observer=vec3(spot+vec2(yaw,-.05-.043*breath)*distance,distance);
 vec3 ray=normalize(vec3(spot+aux,.0)-observer);
 vec2 q=spot+aux;
 float z=0.;
 for(int i=0;i<4;i++){
    z=faceZ(q);
    q=spot+aux+(ray.xy/ray.z)*z;
 }
 // DOF changes with the local height of the cheek and nose.
 vec2 lens=aperture();
 float near=E(2.02,.73,scale);
 vec2 raw=q;
 float dr=min(length(q),length(q-vec2(11.59,-.16)));
 float defocus=.0038+.037*abs(z-.04)+.019*(1.-broad)*ramp(.88,2.3,dr);
 q+=lens*(.0014+defocus*ramp(.48,1.52,dr))*(1.-filling);
 bool right=q.x>5.75;
 float signX=right?-1.:1.;
 vec2 orig=right?vec2(11.578,-.183):vec2(0.);
 vec2 rel=(q-orig)*vec2(signX,1.);
 vec2 localG=gaze*vec2(signX,1.);
 vec2 eyeQ=rel-localG;
 // The top lash line moves independently of the iris.
 float lid=.60-.137*rel.x*rel.x-.128*rel.x-.123*narrowing+.035*breath;
 float floorL=-1.11+.118*rel.x*rel.x-.03*rel.x;
 float lidMask=ramp(lid+.025,lid-.18,rel.y)*ramp(floorL-.083,floorL+.085,rel.y);
 float r=length(eyeQ);
 float dilation=.317+.078*E(.74,2.28,T)+.045*E(3.03,4.09,T)-.111*E(4.14,5.13,T)+.106*filling;
 float closeness=(1.-ramp(2.03,3.73,scale));
 vec2 skinQ=q;
 skinQ.y+=ramp(lid-.52,lid+.018,rel.y)*ramp(lid+1.7,lid+.05,rel.y)*(.134*narrowing-.035*breath);
 skinQ-=.91*gaze*(ramp(1.57,.77,length(rel))*lidMask);
 vec2 baseUV=(vec2(2226.,3359.)+skinQ*vec2(149.,-149.))/vec2(6336.,9151.);
 vec3 rawSkin=texture(plateC,baseUV).rgb;
 vec2 closeUV=vec2(.537,.445)+vec2(.187,-.28)*(rel-vec2(.018,.046)-localG*.36*ramp(1.6,1.,r));
 vec3 hi=texture(plate,clamp(closeUV,.001,.999)).rgb;
 float high=closeness*(1.-ramp(2.27,2.59,abs(rel.x)))*(1.-ramp(1.26,1.53,abs(rel.y)));
 vec3 skin=mix(rawSkin,hi*vec3(.88,.89,.91),high);
 float seam=1.-ramp(.0,.24,abs(rel.y-floorL));
 float dark=ramp(.12,.48,rel.y)*(1.-ramp(.064,.29,skin.g));
 float warm=mix(ramp(1.12,-1.83,rel.x),ramp(12.8,-2.7,q.x),1.-closeness)*(.64+.25*sin(.8*T+q.x*.09));
 float edge=E(.8,2.2,T);
 vec3 key=vec3(.38,.62,.91)+vec3(.071,.114,.142)*(1.-closeness)+vec3(.96,.55,.27)*warm;
 vec3 bulb=vec3(.24,.49,.84)*(.48+.21*breath);
 vec3 albedo=pow(max(vec3(.0),skin),vec3(2.44));
 vec3 result=albedo*key*(.44+.27*ramp(-2.2,1.8,q.y));
 result+=pow(albedo,vec3(1.9))*bulb*(.48+.14*seam);
 // A transmitted warm strip runs across the cheek as the distant
 // meteor moves. The pore contrast comes from the wet portrait.
 vec3 skinLow=mix(textureLod(plateC,baseUV,3.42).rgb,textureLod(plate,clamp(closeUV,.001,.999),3.21).rgb*vec3(.88,.89,.91),high);
 float sweep=gauss((q.x-3.2+3.1*sin(.89*T))*.21)*gauss((T-.78)/.94);
 float grazing=sat(.59-.073*q.x+.24*q.y+.31*sweep);
 result=skinLight(result,skin-skinLow,grazing,1.-.86*lidMask);
 result+=vec3(.089,.042,.015)*sweep*pow(albedo,vec3(1.31));
 // Recessed pigment, curved aqueous surface and resolved tear film.
 vec3 C=vec3(.0,.0,-1.19);
 vec3 R=normalize(vec3(ray.xy*vec2(signX,1.),ray.z));
 vec3 O=vec3(eyeQ,.04)-R*3.7;
 vec2 h=sphere(O-C,R,1.54);
 if(h.x<10.&&r<1.39){
   vec3 hp=O+R*h.x;
   vec3 N=normalize(hp-C);
   N=normalize(N+.00035*flow(hp*41.+vec3(.0,.11*T,0.)));
   vec3 rt=refract(R,N,1./1.376);
   vec2 pos=mix(eyeQ,hp.xy-rt.xy*(hp.z+.063)/rt.z,.41);
   float irisR=length(pos);
   vec3 detail=irisPattern(right?rot(-.61)*vec2(-pos.x,pos.y):pos,R.xy+.16*N.xy,dilation,near);
   float lidShadow=ramp(lid+.08,lid-.59,rel.y);
   float cover=ramp(1.067,.920,irisR)*lidMask;
   float lash=1.-.95*dark;
   vec3 iris=detail*lidShadow*lash*(.50+1.19*sat(.56+.52*pos.y-.35*pos.x));
   vec3 pupil=vec3(.0014,.0027,.0041);
   iris*=mix(.123,.78,closeness)*(.74+.33*ramp(.47,-.65,rel.y));
   iris=mix(pupil,iris,ramp(dilation-.006,dilation+.022,irisR));
   result=mix(result,iris,cover);
   vec3 refl=reflect(R,N);
   float F=.025+.975*pow(1.-max(0.,dot(N,-R)),5.);
   vec3 incoming=normalize(vec3(signX*(-.39+.06*breath),.33+.05*breath,1.));
   float d=length(refl-incoming);
   float solar=.54*gauss(d/.046)+.13*gauss(d/.123)+1.8*gauss(d/.020);
   vec3 sheen=vec3(.82,.94,1.)*solar*mix(.54,1.1,closeness);
   vec3 skyVec=normalize(vec3((pos*vec2(signX,1.)-vec2(.04+.028*breath,.025))*.95,.84));
   skyVec.xy=rot(-.08+.053*T)*skyVec.xy;
   vec3 stars=sky(skyVec,.16);
   vec3 milky=sky(skyVec,2.53);
   vec3 reflected=(stars*vec3(1.03,1.47,1.86)+1.43*max(vec3(0),milky-.004))*(.069+.82*closeness);
   float horizon=gauss((refl.y+.53-.046*refl.x)/.067);
   reflected+=F*vec3(.17,.40,.68)*(.36+.64*horizon);
   reflected+=F*vec3(.33,.25,.19)*ramp(.45,.83,refl.y);
   if(T<2.64){
     // Coast, revisited at the very end. On the cornea the path bends,
     // and the upper eyelid shadows the first few fragments.
     vec2 mapped=pos*vec2(signX,1.)*(1.54+.76*dot(pos,pos))+vec2(.106,.084);
     vec3 axis=vec3(-sin(.422),tan(.266),-cos(.422));
     vec3 toSky=aim(vec3(0),axis)*normalize(vec3(mapped-vec2(.186,0.),.849));
     reflected+=visitor(toSky,T+.061)*(.58+3.12*closeness);
   }
   sheen+=reflected+reflectedCoast(refl,dot(N,-R),-.08+.04*T)*(.45+.49*closeness);
   // Tiny changes of grazing angle break the reflection into glints
   // where water wets the lower lid.
   float filmBand=gauss((rel.y-floorL-.105-.026*refl.x)*19.);
   float glint=sat(dot(refl,normalize(vec3(.016,-.91,.28))));
   sheen+=filmBand*vec3(.051,.107,.145)*(.18+.53*glint);
   result+=sheen*lidMask*lash*ramp(1.038,.78,irisR)*(1.-E(5.26,6.24,T));
   if(T>5.04){
     // Light becomes visible *behind* the aperture. The pupil actually
     // clips the rays until the lens has crossed the ring of muscle.
     float seen=E(5.04,6.59,T);
     float wave=gauss((T-5.69)*3.27);
     float distort=fn(vec3(normalize(pos+1.e-5)*18.,T*.71),4,.64);
     float open=ramp(dilation+.011,dilation-.015,irisR+.021*distort*wave);
     vec2 dir=rot(.51-.28*seen)*xy*mix(.47,1.,seen);
     float bend=.061*(1.-seen)/(.11+length(xy));
     vec2 film=mix(dir+xy*bend,xy,seen);
     vec3 field=firstGlow(film);
     float A=atan(pos.y,pos.x);
     float inlet=E(5.05,5.76,T);
     float radius=irisR/dilation;
     vec3 needle=vec3(normalize(pos+1.e-6)*16.,radius*1.64+.78*T);
     vec3 band=flow(needle*.391+.64*T);
     float g=f5(needle*2.3+band*1.2);
     float wake=gauss((radius-.96+.06*g)/.089);
     float ridge=gauss((radius-1.02+.047*g)*99.);
     float corona=gauss((g-.083)*9.3);
     float sun=gauss((A-.89+.72*inlet)/.48);
     float lead=.058+.92*sun+.40*sat(.31+.63*cos(3.*A-.46*T));
     vec3 veil=lead*wave*vec3(2.43,.86,.24)*(.18+1.41*corona+.18*distort);
     veil*=.98*wake+ridge*.76+.04*gauss((radius-1.0)*2.1);
     vec3 dawn=vec3(1.38,.58,.185)*psf(vec2(radius,0.),.29)*gauss((T-5.78)/.14);
     field+=dawn*.74;
     field*=.86+.74*wave;
     float edgeHot=gauss((irisR-dilation-.032)*27.);
     result+=vec3(1.,.51,.13)*(.38*edgeHot+.031)*gauss((T-5.91)*5.)*detail*2.;
     result=mix(result,field,open*E(5.20,6.03,T))+veil;
   }
 }
 float smallRipples=fn(vec3(42.*q.x,11.*q.y,T*.56),4,.51);
 float meniscus=gauss((rel.y-floorL-.038-.016*smallRipples)/.013);
 result+=vec3(.091,.23,.38)*meniscus*gauss((rel.x-.23)/1.22)*(.45+.75*smallRipples)*ramp(.11,.51,skin.g);
 float pool=gauss((rel.y-floorL-.10-.031*smallRipples)/.044)*gauss((rel.x+.28)/.89);
 result+=vec3(.08,.114,.175)*pool*(.26+1.55*gauss((smallRipples-.16)*15.))*lidMask;
 return result*E(-.18,.36,T);
}
vec3 scene(vec2 xy){
 if(filmTime>=6.66)return firstGlow(xy);
 return windowAt(xy);
}
