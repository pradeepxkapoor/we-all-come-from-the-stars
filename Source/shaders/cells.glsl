// From suspended microdroplets to a necking vesicle, followed by a focal
// occlusion. The interior changes in several steps, not an abiogenesis claim.
#include "valves"
float split,epoch,clockCell;
vec3 axis=normalize(vec3(.79,.34,-.27));
vec3 smoothField(vec3 p){
 vec3 a=floor(p);
 vec3 f=fract(p);
 return textureLod(noiseTex,(a+f*f*(3.-2.*f)+.5)/128.,0.).xyz-.5;
}
vec3 gentle(vec3 p){
 return smoothField(p)+.42*smoothField(spinM*p*1.92+16.)+.21*smoothField(p*4.01+1.);
}
float cellShape(vec3 pt){
 vec3 q=pt+.024*gentle(pt*4.1+vec3(.32*clockCell,.19*t,0.));
 q.xy=rot(.092*sin(1.27*clockCell))*q.xy;
 float a=length(q+axis*split*.44)-.44+.084*split;
 float b=length(q-axis*split*.51)-.432+.093*split;
 float k=.376-.323*split;
 float h=clamp(.5+.5*(b-a)/k,0.,1.);
 return mix(b,a,h)-k*h*(1.-h);
}
vec3 cNormal(vec3 p){
 vec2 e=vec2(.002,0);
 return normalize(vec3(cellShape(p+e.xyy)-cellShape(p-e.xyy),cellShape(p+e.yxy)-cellShape(p-e.yxy),cellShape(p+e.yyx)-cellShape(p-e.yyx)));
}
vec3 surf(vec3 pos,vec3 N,vec3 dir,vec3 base,float s){
 vec3 w=flow(24.*pos+.2*t);
 vec3 nrm=normalize(N+.082*w+.045*flow(pos*127.+.12*t));
 vec3 light=normalize(vec3(-.48,.93,.54));
 float spec=max(0.,dot(light,reflect(dir,nrm)));
 float orient=max(.0,dot(-dir,nrm));
 float height=dot(nrm,light);
 float env=pow(max(0.,1.-orient),2.2);
 float grazing=gauss((orient-.22)/.088)+.48*gauss((orient-.34)/.024);
 float thin=pow(max(.0,1.-orient),.75);
 float fresh=gauss((orient-.40)*39.)*(.29+.56*w.y);
 vec3 inter=pos*vec3(38.,37.,52.)+.85*gentle(pos*14.+.14*t);
 float vesicles=fn(inter,4,.56);
 float curl=gauss((vesicles-.16+.14*w.z)/.091);
 float film=gauss((f3(pos*71.+.71*w)-.06)/.064);
 float pores=ramp(.31,.57,vesicles);
 float edge=pow(1.-orient,.84);
 vec3 foam=vec3(.15,.49,.56)*(.4+.53*height)+vec3(.29,.092,.037)*(.59-.5*height);
 vec3 lightColor=vec3(.69,.88,.90);
 lightColor=mix(lightColor,vec3(1.,.77,.46),ramp(.36,-.65,N.y));
 vec3 c=base*(1.-.71*thin);
 c+=foam*(.31*env+.34*grazing+fresh*.52)*s;
 c+=lightColor*(pow(spec,222.)*.46+pow(spec,27.)*.067)*s;
 c+=lightColor*.0065*(1.4+height)*s;
 c+=lightColor*(.052*pores+.019*curl+.011*film)*(.19+edge+.32*height)*s;
 c+=vec3(.131,.381,.36)*gauss((orient-.335+.052*w.y)*25.)*(.36+.56*curl+.42*pores)*s;
 // Thin refracting pellicle. The moving indentation concentrates
 // and then splits the surface highlight as it tightens.
 float ruffle=fn(49.*pos+2.14*w,4,.53);
 float line=gauss((ruffle-.053-.22*vesicles)*24.);
 float mica=pow(sat(dot(reflect(dir,nrm),normalize(vec3(.69,.47,-.31)))),83.);
 float flare=pow(sat(dot(reflect(dir,nrm),normalize(vec3(-.81,.17,-.65)))),21.);
 c*=.87+.18*vesicles+.11*ruffle;
 c+=s*(vec3(.189,.547,.59)*(.41*mica+.096*env*line)+vec3(.72,.382,.098)*(.34*flare+.15*grazing*pores));
 c+=s*vec3(.061,.17,.209)*gauss((orient-.632-.067*ruffle)*67.)*(.12+.47*curl);
 c+=s*vec3(.011,.058,.061)*line*(.22+sat(height));
 return c;
}
vec3 scene(vec2 p){
 clockCell=t-53.;
 float a=sat(clockCell/6.42);
 epoch=E(53.4,56.1,t);
 split=E(55.02,57.41,t);
 float enter=E(57.0,59.45,t);
 // Carry the bell's expansion into the microscopic view. Logarithmic
 // approach keeps image magnification growing across the change of clocks.
 // A short extra push at the change of scale carries the cell out
 // through the bell. The following division stays on its sound cue.
 float dt=filmTime-55.105;
 float coverage=E(53.51,54.51,filmTime)*(1.-E(55.83,56.85,filmTime));
 float carry=coverage*dt*gauss(dt/.496);
 float distanceZ=exp(mix(log(5.82),log(1.438),E(53.41,57.80,filmTime))-.68*carry);
 vec3 cam=vec3(.32-.68*a-.13*enter,.06+.08*sin(t*1.29),distanceZ-1.11*enter);
 vec3 target=vec3(-.26*(1.-epoch),.04,0.)-axis*.373*enter;
 // Lead the inside of the bell toward the moving nucleus. At the
 // next scale the turn is already underway before the membrane clears.
 float pass=filmTime-60.;
 float arc=pass*gauss(pass/.456)*E(58.87,59.4,filmTime);
 vec2 drift=vec2(.119,-.052)*carry+vec2(.207,.096)*arc;
 vec3 rd=filmray(rot(.08*clockCell-.25+.15*carry+.31*arc)*(p-drift),cam,target,.89);
 mat3 M=aim(cam,target);
 vec3 laser=M*vec3(aperture(),0.);
 float focus=max(.138,length(target-cam)-.19-.07*enter);
 float dive=E(58.20,58.95,t);
 vec3 lens=laser*mix(.00685+.034*(1.-epoch)-.00384*enter,.00145,dive);
 rd=normalize(rd*focus-lens);
 cam+=lens;
 vec3 base=mix(vec3(.002,.012,.022),vec3(.044,.158,.167),sat(.42+.85*rd.y-.37*rd.x));
 vec3 colour=base*(.36+.90*pow(.5+.49*f5(3.*rd+.14*clockCell),2.));
 colour+=vec3(.046,.041,.015)*sat(.19-rd.y)*(.42+.58*epoch);
 // Trace the moving neck of the foremost membrane.
 vec2 bounds=sphere(cam,rd,.95);
 float d=max(0.,bounds.x);
 bool seen=false;
 vec3 hp;
 for(int i=0;i<85;i++){
    if(d>bounds.y)break;
    hp=cam+rd*d;
    float phi=cellShape(hp);
    if(phi<.00046){seen=true;break;}
    d+=phi*.742;
 }
 if(!seen)d=40.;
 // Differently focused neighbours. Light wraps and refracts around the rim.
 vec3 front=vec3(0.);float hit=100.;
 for(int i=0;i<95;i++){
    vec3 seed=hash33(vec3(i,-1.9,3.0));
    vec3 k=hash33(seed*33.71);
    vec3 pos=(seed-.5)*vec3(5.8,3.51,4.6)-vec3(.37,.00,1.21);
    pos+=vec3(.11*clockCell,.22*sin(t*.81+k.y*20.),.19*cos(1.1*t+k.x*6.));
    float r=.016+.235*pow(k.y,4.);
    // Exclude paths, never individual frames. Deflect a grazing
    // neighbour around the dividing cell in a soft repulsive field.
    float clearance=length(pos);
    float limit=.845+r;
    pos*=1.+.5*(limit-clearance+sqrt(sq(clearance-limit)+.0036))/max(.001,clearance);
    vec2 b=sphere(cam-pos,rd,r);
    if(b.x<.0||b.x>=hit)continue;
    vec3 q=(cam+rd*b.x-pos)/r;
    float m=f3(q*3.+k*58.);
    float dr=dot(q,-rd);
    float shadow=gauss((dr-.44-m*.09)*13.);
    vec3 cytosol=mix(vec3(.044,.138,.142),vec3(.18,.098,.043),k.z);
    float grain=fn(q*9.+1.18*flow(q*3.22+.19*t),5,.49);
    float bubbles=gauss((grain-.26)*17.);
    cytosol+=vec3(.20,.14,.11)*bubbles*(.41+grain);
    cytosol*=.31+.71*sat(.6+1.2*m+.92*q.y);
    vec3 f=surf(q,normalize(q+.128*gentle(q*2.01+.2*t)),rd,cytosol,.41+.22*k.z);
    f+=vec3(.045,.096,.098)*shadow;
    front=mix(colour,f,exp(-.31*b.x));
    hit=b.x;
 }
 if(hit<100.)colour=front;
 if(seen&&d<hit){
   vec3 N=cNormal(hp);
   vec3 beam=refract(rd,N,1./1.05);
   vec3 q=hp;
   vec3 inside=vec3(0.);
   float tr=1.;
   float ds=.0079/max(.27,quality);
   float dep=ds*rng();
   float thickness=.0;
   for(int i=0;i<430;i++,dep+=ds){
     q=hp+beam*dep;
     float sdf=cellShape(q);
     if(sdf>.00051&&i>1)break;
     vec3 c0=q+axis*.436*split,c1=q-axis*.51*split;
     vec3 rel=length(c0)<length(c1)?c0:c1;
     vec3 f=rel;
     f.xy=rot(.39*clockCell+1.6*length(rel))*rel.xy;
     vec3 w=flow(f*7.32+.29*t);
     float inner=length(f-vec3(-.039,.038,.0)+.024*w);
     float op=fn(f*31.+1.48*w,4,.59);
     float bodies=gauss((inner-.158-.012*op)*122.);
     float dist=length(rel);
     float skin=gauss((sdf+.013)*213.);
     float fibers=fn(f*13.3+.773*w+f3(f*61.+.28*t)*.19,3,.62);
     float spine=gauss((fibers+op*.27-.13)/.081)*gauss((dist-.185)/.094);
     vec3 G=rel*12.+.48*w+.3*vec3(sin(t),cos(t),sin(.43*t));
     vec3 cid=floor(G);
     vec3 intra=fract(G)-.5;
     vec3 seeds=hash33(cid+43.);
     float sph=length(intra-.31*(seeds-.5))-.28*seeds.y;
     float vac=gauss(sph*20.)*ramp(.038,.13,seeds.y);
     float org=ramp(.022,-.07,sph);
     float helix=sin(103.*dist+10.*op+13.*rel.y+f3(f*17.7)*3.-3.6*clockCell);
     float comb=gauss((helix-.3)*3.3)*ramp(.24,.059,inner);
     // Looping folded membranes. Long filaments thread between the
     // compartments and the radial field, slipping with the flow.
     vec3 crescent=f+.022*w;
     crescent.xz=rot(.41*clockCell+1.13*crescent.y)*crescent.xz;
     float phi=atan(crescent.y,crescent.x);
     float sheet=crescent.z+.042*sin(4.*phi+.78*clockCell)+.017*op;
     float ribbons=gauss((dist-.231-.024*sin(3.*phi-2.*clockCell))/.039)
        *gauss((sheet+.055)/.073)*gauss(sin(122.*sheet+op*2.3)*4.2);
     float lattice=gauss((fibers-.10)*18.)*gauss((op+.08)*7.);
     float strands=gauss((fibers+.245)*26.)*gauss((sheet+.068*op)/.27)*(.31+1.17*ramp(.0,.5,op));
     float pearl=ramp(.73,.84,cos(phi*14.+.22*t))*ribbons;
     float beads=gauss((length(fract(f*51.+.22*w)-.5)-.17)*13.);
     float thin=gauss((sdf+.041)*282.);
     float cloud=ramp(.156,.091,inner);
     float proteins=ramp(.19,.52,op)*ramp(.0,-.024,sdf);
     float grains=ramp(.28,.48,fn(97.*f+2.04*w+vec3(.22*t,.0,.0),3,.55));
     float density=proteins*(2.+13.*grains)+.19+2.5*cloud+1.4*grains+5.*org+.95*spine+1.1*ribbons;
     vec3 mat=mix(vec3(.006,.031,.037),vec3(.451,.149,.021),ramp(-.19,.42,w.z+.27*op));
     vec3 src=mat*density*(.38+.85*sat(.43+rel.y))*(.33+1.41*grains);
     src+=vec3(.29,.14,.052)*bodies*2.*epoch+vec3(.54,.18,.063)*cloud*(.46+3.76*proteins)*epoch;
     src+=vec3(.029,.14,.22)*(.11+grains);
     src*=.63;
     src+=vec3(.51,.20,.055)*(spine*(1.12+2.3*grains)+comb*1.07)*epoch;
     src+=vec3(.23,.414,.36)*(.75*lattice+.71*strands+.59*pearl)*(.16+.84*epoch);
     src+=vec3(1.21,.65,.22)*ribbons*(.34+1.86*vac+.86*pearl+grains)*epoch;
     src+=vec3(.071,.25,.22)*gauss((sdf+.022+.006*op)*428.)*(.22+1.52*grains+.63*beads);
     src+=vec3(.47,.62,.44)*(.35*vac+.083*beads)*(.49+.99*grains);
     src+=vec3(.042,.25,.26)*skin*(.06+4.09*grains+.82*beads);
     src+=vec3(.13,.52,.48)*thin*(.15+1.22*org+1.8*grains);
     src+=vec3(1.32,.445,.048)*gauss((inner-.14+.024*op)*39.)*(.61+comb+op)*epoch;
     src*=.85*exp(1.26*w.x+1.39*rel.y+.61*op);
     // Tubular compartments wash round the nucleus. Each has a folded
     // inner membrane, a hollow lumen, and a double crest on the lit side.
     vec3 space=crescent*9.21+.123*w+.081*vec3(sin(t*1.42),0.,cos(.81*t));
     vec3 nCell=floor(space);
     vec3 roll=hash33(nCell+vec3(3.91,1.72,11.37));
     vec3 localPos=fract(space)-.5-.19*(roll-.5);
     localPos.xy=rot(6.28*roll.z)*localPos.xy;
     localPos.yz=rot(3.14*roll.y)*localPos.yz;
     localPos.y-=.041*sin(10.*localPos.x+17.*roll.x);
     float wall=length(vec3(max(.0,abs(localPos.x)-.192),localPos.yz));
     float occupy=ramp(.163,.197,inner)*ramp(.0,-.035,sdf)*ramp(.39,.72,roll.x);
     float capsule=gauss((wall-.094)*33.)*occupy;
     float insideV=ramp(.111,.027,wall)*occupy;
     float folds=gauss((cos(89.*localPos.x+5.43*localPos.y+2.4*op)+.18)*3.7);
     float lumen=sat(.48+.9*localPos.y+1.7*localPos.z);
     float membrane=gauss((sdf+.049+.016*op)*149.)*gauss((fibers+.05)*5.7);
     float crista=insideV*(.27+1.7*folds);
     src+=epoch*(vec3(.64,.341,.093)*(capsule*3.01+crista*4.76)*(.46+.86*lumen)
             +vec3(.17,.716,.66)*membrane*(.67+2.14*grains));
     density+=1.48*capsule+3.6*insideV+.68*membrane;
     src+=1.06*epoch*(.51+.49*op)*spine*vec3(.448,.135,.027);
     // Two fans of spindle fibres connect the separating material with
     // the poles. The membrane pulls in along the equator. Expose these as
     // one would with a selective stain, leaving the cytoplasm translucent.
     vec3 rayA=normalize(axis);
     vec3 T=normalize(cross(rayA,vec3(0.,0.,1.)));
     vec3 V=cross(T,rayA);
     vec3 orgpos=q;
     orgpos.xy=rot(.092*sin(1.27*clockCell))*q.xy;
     float along=dot(rayA,orgpos);
     vec2 crossS=vec2(dot(T,orgpos),dot(V,orgpos));
     float waveAngle=atan(crossS.y,crossS.x);
     float spindle=E(54.34,55.89,t)*(1.-E(56.54,56.99,t));
     float waist=(.157+.029*w.x);
     float polar=.277+.408*split;
     float taper=pow(sat(1.-abs(along)/polar),.73);
     float wires=length(crossS)-waist*taper;
     float sheet1=gauss(wires/.018)+.70*gauss((wires+.047*taper)/.013);
     float bands=gauss(sin(waveAngle*15.+.48*w.y+4.72*along+1.4*split)*6.);
     float lane=gauss(sin(waveAngle*8.+3.16*along-.24*t-.59*op)*4.5);
     float radialNet=sheet1*(.33+2.43*bands+.76*lane)*(1.-E(.84,1.04,abs(along)/polar));
     float pole=gauss((abs(along)-polar)/.033)*gauss(length(crossS)/.027);
     float constrict=gauss((along-.021*split)/.021)*gauss((sdf+.015)/.014);
     constrict*=E(55.41,56.26,t)*(1.-E(56.42,57.16,t));
     // Restrict the fibres to two poles. A contracting belt follows
     // the actual membrane in the furrow.
     float cable=gauss((wires-.011*op-.007*w.x)*134.)*bands;
     float furrow=gauss((along-.029*split+.009*op)*59.)*gauss((sdf+.021)*109.);
     float spiral=gauss((sin(13.*waveAngle+7.6*op+11.*sdf-.89*clockCell))/.42);
     float rope=furrow*(1.+2.94*spiral)*spindle;
     vec3 tracer=vec3(.23,.647,.58)*(radialNet*1.76+1.39*cable)+vec3(1.32,.58,.23)*pole*6.2;
     float carrier=gauss((along+.035*sin(waveAngle*3.+.74*t))/.091)*
        gauss((length(crossS)-waist+.037)/.073);
     float chromatin=carrier*gauss(sin(fibers*3.71+sin(7.*waveAngle)+along*41.)*2.36);
     tracer+=vec3(1.43,.419,.091)*chromatin*(1.38+3.16*proteins);
     src+=tracer*spindle+vec3(.96,.61,.206)*rope*2.55;
     src*=.79+.44*ramp(-.19,.21,rel.y-.34*rel.x)+.19*op;
     src+=vec3(.20,.674,.69)*constrict*(2.31+7.94*grains+5.67*lattice);
     src+=vec3(.038,.32,.32)*(.35+1.2*grains)*vac*(1.-cloud);
     density+=.47*spindle*radialNet+1.7*chromatin*spindle;
     inside+=ds*tr*src;
     tr*=exp(-ds*(density*1.37+bodies*6.8+cloud*1.4+skin*3.5));
     thickness+=ds;
   }
   vec3 back=colour*tr+inside*vec3(1.21,1.19,1.11);
   back+=vec3(.011,.041,.056)*gauss((thickness-.168)*10.)*sat(.52+.84*N.y);
   if(thickness>.009){
      vec3 N2=-cNormal(q);
      back=mix(back,surf(q,N2,beam,back,.56),.62*tr);
   }
   colour=surf(hp,N,rd,back,.94);
   colour*=.91+.15*E(55.,58.,t);
 }
 return plankton(colour,cam,rd,min(d,hit));
}
