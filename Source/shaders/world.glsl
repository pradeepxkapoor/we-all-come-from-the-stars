#include "clasts"
#include "orbit"
const vec3 STRIKE=vec3(-.76,.56,.329);
uniform sampler3D ejecta;
layout(std430,binding=5) readonly buffer TileLists {uint tileMask[];};
layout(std430,binding=6) readonly buffer Stones {vec4 piece[];};
void fragments(inout vec3 bg,inout float endT,vec3 ro,vec3 rd,float age,vec3 sun){
  ivec2 bin=ivec2(floor((rd.xy/-rd.z+1.)*32.));
  if(any(lessThan(bin,ivec2(0)))||any(greaterThanEqual(bin,ivec2(64))))return;
  for(int j=0;j<16;j++){
     uint bits=tileMask[(bin.x+64*bin.y)*16+j];
     while(bits!=0u){
        int i=j*32+findLSB(bits);bits&=bits-1u;
        vec4 fragData=piece[i];
        vec3 x=ro-fragData.xyz;
        float rad=fragData.w;
        vec2 b=sphere(x,rd,rad*1.27);
        if(b.x>endT||b.x<.0)continue;
        vec3 s=hash33(vec3(float(i),81.01,1.74));
        mat2 tw=rot(52.*s.x+age*(1.8*s.y+1.4));
        vec3 scale=vec3(1.,.51+.48*s.z,.52+.39*s.y);
        float rayH=b.x;
        for(int k=0;k<15;k++){
           vec3 p=(x+rd*rayH)/rad;p.xy=tw*p.xy;
           float m=fn(p*3.6+s*75.,4,.58);
           float r=length(p/scale)-.87-.23*m;
           if(r<.015){
              vec3 N=normalize(p/(scale*scale));N.xy=transpose(tw)*N.xy;
              vec3 bounce=normalize(normalize(STRIKE)-fragData.xyz);
              float heat=pow(sat(.45+.58*dot(bounce,N)),2.);
              bg=rock(p,N,rd,sun,vec3(.31,.24,.21),s.y*54.);
              float strip=gauss((m-.09)*16.)+.35*gauss((f3(p*9.)+.021)*18.);
              bg+=vec3(1.57,.42,.071)*(.12*heat+.46*strip)*(.28+.71*s.x)*exp(-age*.57);
              bg+=vec3(1.7,.89,.38)*heat*gauss(age/.73);
              endT=rayH;
              break;
           }
           rayH+=max(.003,.51*r)*rad;
           if(rayH>min(b.y,endT))break;
        }
     }
  }
}
float scar(vec3 h,float age){
    float d=distance(normalize(h),normalize(STRIKE));
    float size=.043+.34*E(-.042,.47,age);
    float r=d/size;
    float rim=.077*gauss((r-.85)*5.55);
    float hollow=-.184*gauss(r*1.65);
    float wake=.036*gauss((d-.14-age*1.16)*9.)*gauss((age-.28)/.75);
    float bounce=.046*gauss((age-.68)*4.64)*gauss(r*2.);
    return ((rim+hollow)*gauss((age-.39)/.56)+wake+bounce)*E(-.025,.19,age)*(1.-E(1.10,1.92,age));
}
float terrain(vec3 x, float age){return length(x)-1.-scar(x,age);}
float collision(vec3 ro,vec3 rd,float age,float original,inout vec3 nrm){
    vec3 centre=normalize(STRIKE);
    vec2 cap=sphere(ro-centre,rd,1.52);
    if(age<-.02||age>1.92||cap.y<0.||cap.x>original)return original;
    vec2 segment=sphere(ro,rd,1.13);
    if(segment.y<0.)return original;
    float h=max(cap.x,segment.x);
    if(h>segment.y)return original;
    for(int j=0;j<116;j++){
       if(h>segment.y)return 1e4;
       vec3 x=ro+h*rd;
       float v=terrain(x,age);
       if(v<.00024){
          vec2 u=vec2(.00084,.0);
          nrm=normalize(vec3(terrain(x+u.xyy,age)-terrain(x-u.xyy,age),
                             terrain(x+u.yxy,age)-terrain(x-u.yxy,age),
                             terrain(x+u.yyx,age)-terrain(x-u.yyx,age)));
          return h;
       }
       h+=max(.0005,.45*v);
    }
    return original;
}
vec3 excavation(vec3 bg,vec3 ro,vec3 rd,float last,float age){
   vec3 centre=normalize(STRIKE);
   vec2 span=sphere(ro-centre,rd,min(1.635,.12+2.85*age));
   if(span.y<.0||span.x>last)return bg;
   float stepSize=.017/max(.60,quality);
   float h=max(.0,span.x)+stepSize*rng();
   last=min(last,span.y);
   float T=1.;
   vec3 colour=vec3(0);
   float flash=gauss((age-.16)/.36);
   float shroud=1.-E(1.23,2.84,age);
   for(int j=0;j<448;j++,h+=stepSize){
      if(h>last||T<.007)break;
      vec3 x=ro+h*rd-centre;
      vec3 uv=x/3.32+.5;
      float d=textureLod(ejecta,uv,.0).x;
      if(d<.00015)continue;
      vec3 q=x/(.23+.70*age);
      vec3 flow0=flow(7.4*q+.26*age);
      float n0=fn(q*10.25+flow0*2.1,5,.60);
      float n1=f3(q*57.+flow0*.43);
      float ash=textureLod(ejecta,uv+flow0*vec3(.0065),0.).r;
      float rho=mix(d,ash,.45)*exp(2.80*n0+1.16*n1);
      float dens=pow(rho,.81);
      float extinction=1.-exp(-dens*stepSize*(.117+.18*age)*shroud);
      float r=length(x);
      float edge=dot(x,centre);
      float front=gauss((length(q)-1.54)*2.);
      float hot=(.37+.59*flash+.24*front+.092*log(1.+dens)+.24*n0+.085*n1)/(1.+age*.24);
      float occ=textureLod(ejecta,uv+vec3(-.022,.015,.006),0.).r;
      float sun=.19+.81*exp(-.119*occ);
      float fire=exp(-2.3*r)*(.35+1.73*flash);
      vec3 c=mix(vec3(.042,.017,.009),vec3(1.41,.265,.027),ramp(.17,.70,hot));
      c=mix(c,vec3(3.13,1.48,.35),ramp(.66,1.26,hot));
      c+=vec3(.85,.40,.092)*fire;
      c*=mix(sun,1.,.81*flash+.07);
      c+=vec3(.084,.071,.069)*sun*ramp(-.13,.54,edge)*ramp(.29,1.52,age);
      colour+=T*extinction*c;
      T*=1.-extinction;
   }
   return colour+T*bg;
}
vec3 wind(vec3 p,float time){
 p.yz=rot(.27)*p.yz;
 p.xz=rot(time+.17*p.y+.042*sin(p.y*9.+time))*p.xz;
 return p;
}
float boundary(vec3 p){
 vec3 q=p*3.43+2.4*flow(p*3.92);
 return fn(q,5,.60);
}
// A scalar height profile describes uplifted impact rims and eroded
// depressions on the smaller body. Reuse the same shape at grazing light.
float craterTop(vec3 d){
   vec3 p=d*3.9+vec3(3.8,6.3,-2.21);
   float h=.046*fn(p,6,.54);
   float amp=.019;
   for(int i=0;i<3;i++){
      vec3 site=hash33(floor(p)+15.9)*.51+.244;
      float dis=length(fract(p)-site)/(.147+.167*site.z);
      float ring=gauss((dis-.781)*8.6)-1.81*gauss(dis*1.97)+.33*gauss(dis*11.);
      h+=amp*ring;
      p=spinM*p*2.73+vec3(2.31,.754,4.91);
      amp*=.41;
   }
   return h;
}
vec3 planetoid(vec3 nrm,vec3 rd,vec3 sun,vec3 earth,float age){
    mat2 r=rot(age*1.58);
    vec3 v=nrm;v.xy=r*v.xy;
    vec2 e=vec2(.0054,0);
    float h=craterTop(v);
    vec3 dh=(vec3(craterTop(v+e.xyy),craterTop(v+e.yxy),craterTop(v+e.yyx))-h)/e.x;
    dh.xy=transpose(r)*dh.xy;
    vec3 N=normalize(nrm-.69*(dh-nrm*dot(nrm,dh)));
    vec3 l=normalize(sun+vec3(-.056,.02,.24));
    float direct=sat(dot(N,l))*ramp(-.22,.038,dot(nrm,l));
    float secondary=sat(dot(N,earth))*.64+.28*sat(dot(nrm,earth));
    float reflected=pow(sat(dot(N,normalize(earth-rd))),8.);
    float vein=gauss((fn(14.*v+.77*flow(v*6.),5,.57)+.13)*26.)*ramp(.29,-.32,h*17.);
    float ridge=fn(v*37.,4,.53);
    vec3 smoulder=(.38+.91*secondary+.82*vein)*vec3(.136,.032,.009);
    smoulder*=.28+.9*ramp(-.77,.08,age);
    vec3 regolith=mix(vec3(.096,.084,.077),vec3(.405,.36,.29),ramp(-.03,.03,h+.022*ridge));
    vec3 rim=vec3(.20,.117,.056)*pow(1.-abs(dot(nrm,rd)),4.);
    return regolith*(direct*2.32+.099+.037*ridge)+smoulder*(.41+1.74*reflected+.5*ridge)+rim;
}
// Convective rafts float on an emissive magma ocean. The nearest
// two local solidification centres give the width of each hot joint.
// This small-scale crust co-moves with the planet, not the camera.
vec4 raft(vec3 x){
    vec3 cage=floor(x);
    vec3 local=fract(x);
    float d1=17.,d2=18.;
    vec3 slope=vec3(0);
    for(int ix=-1;ix<=1;ix++)for(int iy=-1;iy<=1;iy++)for(int iz=-1;iz<=1;iz++){
        vec3 a=vec3(ix,iy,iz);
        vec3 id=hash33(cage+a);
        vec3 dist=a+.16+.68*id-local;
        float v=dot(dist,dist);
        d2=min(d2,max(d1,v));
        if(v<d1){
            slope=id-.5;
            d1=v;
        }
    }
    return vec4(slope,sqrt(d2)-sqrt(d1));
}
// In the time lapse every rocky outcrop is fixed in co-rotating coordinates.
// One rugged height field controls relief, where the skin congeals first,
// and the shoreline as the basins fill. Heights are relative to a datum.
vec3 crustSpace(vec3 h){
    return wind(h,-1.14+.24*(t-42.9));
}
float hypsometry(vec3 m){
    vec3 v=m+.088*flow(3.83*m)+.017*flow(15.14*m);
    vec3 q=4.29*v+vec3(4.31,-12.2,.63);
    float broad=fn(q,5,.60);
    float ridge=abs(fn(1.77*q+flow(1.21*q),5,.52));
    float upland=pow(max(.0,1.-1.91*ridge),2.);
    float shelf=fn(4.7*q+1.36*flow(3.1*q),5,.57);
    float wrinkle=fn(v*105.2,4,.56);
    vec3 axis=vec3(-.273,-.164,.947);
    float downwarp=gauss(length((v-axis)*vec3(1.96,2.05,2.3)));
    vec3 crater=wind(normalize(STRIKE),-1.14+.24*(44.15-42.9));
    float r=length(v-crater);
    float oldBasin=.076*gauss((r-.343)*13.)-.163*gauss(r*5.41);
    // A basin pair, separated by a broken sill and a long flooded channel.
    vec3 bay=v-vec3(-.404,.027,.918);
    float basin=gauss(length(bay*vec3(3.96,5.58,4.)))+.74*gauss(length((bay-vec3(.43,-.303,.05))*vec3(5.7,3.67,4.)));
    float sill=gauss((bay.x+.46*bay.y-.167)*17.)*gauss(length(bay.xy)*1.58);
    return .509*broad+.209*shelf+.069*wrinkle+.118*upland+oldBasin-.179*downwarp-.148*basin+.082*sill;
}
vec3 uplift(vec3 h,vec3 m,float z){
    // Local relief modulates the incoming and reflected light as continents
    // emerge. Evaluate slopes in the same frame in which height is defined.
    vec3 u=normalize(cross(h,abs(h.y)<.92?vec3(0,1,0):vec3(1,0,0)));
    vec3 v=cross(h,u);
    float span=.0043;
    float gx=hypsometry(crustSpace(normalize(h+u*span)))-z;
    float gy=hypsometry(crustSpace(normalize(h+v*span)))-z;
    vec3 grain=flow(m*216.7+flow(m*41.3));
    return normalize(h-5.13*(gx*u+gy*v)+.17*grain);
}
vec3 basalt(vec3 h,vec3 nrm,vec3 light,vec3 eye,float cooling,float impact,float hitdist,float elevation,vec3 cliff){
 vec3 m=crustSpace(h);
 float wide=boundary(m);
 vec3 q=m+.096*flow(m*5.+.06*t)+.031*flow(m*14.);
 float crack=fn(q*24.,6,.56);
 float pores=fn(q*111.,4,.61);
 float continent=fn(q*6.4,6,.57);
 float micro=fn(q*43.+.87*flow(q*25.),6,.60);
 float arc=abs(crack+.085*pores);
 float line=gauss(arc*21.)*ramp(-.17,.24,continent+.35*micro);
 float rift=gauss((abs(wide)+.12*crack)*9.)*(.5+.64*micro);
 float r=.096+.86*E(44.20,45.77,t);
 float shock=gauss((hitdist-1.68*r)*15.)*impact;
 float magma=ramp(-.23,.29,wide+crack*.48+pores*.29)*ramp(-.42,.48,continent);
 vec4 slab=raft(13.3*q+1.86*flow(q*8.+.067*t)+.092*flow(q*51.));
 vec4 shards=raft(49.7*q+.67*flow(q*21.3)+.31*flow(q*79.));
 float activeEdge=gauss(slab.w*21.)*(.28+.69*sat(.6+pores));
 float coolingFilm=ramp(.071,.37,slab.w)*ramp(-.31,.14,continent-.31*micro);
 float veins=gauss(shards.w*32.)*ramp(-.28,.22,crack+.25*continent);
 float broken=gauss((hitdist-1.76*r-.095*crack)*7.)*ramp(44.07,44.42,t)*(1.-E(45.19,46.54,t));
 float heat=magma+.72*line+.66*rift+.31*gauss(micro*30.)*ramp(.0,.41,pores);
 heat*=1.-.71*coolingFilm;
 heat+=.79*activeEdge+.27*veins+.157*broken;
 heat+=broken*(.86*activeEdge+.78*veins+max(0.,.34+.63*micro));
 heat+=shock*(.83+1.92*pores)+.60*impact*exp(-hitdist*1.5);
 heat+=gauss((t-44.81)/.84)*gauss(hitdist*2.95)*ramp(44.08,44.47,t)*(1.85+.58*micro);
 heat*=.39+.40*E(44.04,44.74,t)-.30*E(45.16,46.99,t);
 // Solidification advances in from the margins of individual channels.
 // Small orange fissures persist as the neighbouring crust goes dark.
 float apertureWidth=sat(.88*heat+.083*pores+.155*activeEdge);
 float closed=ramp(.025+.33*apertureWidth,.49+.49*apertureWidth,cooling);
 heat*=1.-closed;
 float rim=sat(-dot(nrm,eye));
 vec3 forge=mix(vec3(.72,.035,.002),vec3(1.72,.28,.008),ramp(.27,.96,heat));
 forge=mix(forge,vec3(2.52,1.45,.47),ramp(1.02,1.85,heat));
 vec3 topo=textureLod(plateB,latlong(m),.5).rgb;
 // The hottest fissures sit below solid plates. Their bevels catch raking
 // light, and the thermal wave travels away from the point of contact.
 float fracture=gauss((abs(crack+.144*pores)-.046)*34.);
 float ridge=fracture*sat(.74+.66*micro);
 float compress=gauss((hitdist-1.93*E(44.19,45.88,t)+.035*pores)*42.)*impact;
 heat+=((.118+.49*magma)*ridge+.28*compress)*(.28+.98*impact)*(1.-closed);
 vec3 norm=normalize(nrm+.19*flow(m*42.)+.14*flow(m*98.)+.21*flow(213.*m)+.21*flow(m*12.));
 norm=normalize(norm+.57*slab.xyz+.186*shards.xyz);
 float stone=sat(dot(norm,light))*(.15+.11*pores+.13*luma(topo))*(.88+.31*coolingFilm);
 float redHeat=gauss(slab.w*7.67);
 forge+=vec3(.82,.101,.008)*(.42+redHeat)*broken;
 forge+=vec3(.19,.048,.009)*redHeat*(1.-coolingFilm);
 // In slanting morning light, ash and fresh dark lava have different relief.
 vec3 l=normalize(light+.145*vec3(.0,.0,1.));
 float outcrop=ramp(-.169,.296,elevation+.094*crack+.16*micro);
 float sulphur=ramp(.01,.235,.24*micro+.26*crack+.28*pores);
 float direct=sat(dot(cliff,l))*ramp(-.18,.064,dot(light,h));
 vec3 mineral=mix(vec3(.041,.028,.024),vec3(.302,.193,.097),outcrop);
 mineral=mix(mineral,vec3(.184,.147,.126),sulphur*.46);
 float shelfBand=gauss((abs(elevation+.023*micro-.032)-.061)*46.);
 mineral*=.868+.252*crack+.341*micro+.18*pores+.215*ridge+.147*shelfBand;
 mineral*=.61+.39*ramp(-.35,.09,elevation);
 vec3 skylight=vec3(.063,.072,.103)*(.41+.59*ramp(-.64,.51,dot(h,light)));
 float gloss=pow(sat(dot(reflect(eye,cliff),light)),32.)*.044;
 vec3 ledge=mineral*(vec3(1.24,.977,.742)*direct+skylight)
           +gloss*ramp(-.036,.096,dot(light,h))*vec3(1.,.913,.81);
 vec3 rockface=mix(stone*vec3(.59,.56,.54),ledge,ramp(.0,.6,cooling));
 // The last radiating joints are very narrow and carry through the
 // plateau phase. They die first at the bottom of the cooling basins.
 float dry=ramp(-.27,-.061,elevation);
 float twilight=ramp(45.79,46.32,t)*ramp(47.31,46.42,t+.27*crack+.137*continent);
 float network=gauss(slab.w*31.)*ramp(-.24,.365,wide+.31*pores)+.41*line*line+.54*rift*rift;
 float magmaVein=network*network*(.28+.81*sat(.47+micro+.53*pores));
 vec3 ember=vec3(1.34,.104,.007)*twilight*dry*magmaVein;
 return (forge*heat*heat+rockface+ember)*(.55+.46*rim);
}
// Storm light diffuses through the projected cloud field. Carry the
// sources with the same angular wind as the clouds. Their flashes don't
// relight the whole globe or reset the camera exposure.
vec3 intracloud(vec3 n, float cloud){
    if(filmTime<43.35||filmTime>45.23)return vec3(.0);
    float heat=.0;
    for(int j=0;j<5;j++){
        float when=j==0?43.66:j==1?43.874:j==2?44.243:j==3?44.347:44.87;
        float dt=filmTime-when;
        if(abs(dt)>.36)continue;
        vec3 p=j==0?vec3(.61,-.26,.735):j==1?vec3(.504,-.293,.816):j==2?
          vec3(.807,.10,.591):j==3?vec3(.762,.05,.661):vec3(.49,-.36,.79);
        vec3 anchor=wind(normalize(p),2.9+.31*(47.11+1.136*(when-43.66)-46.45));
        vec3 v=n-anchor;
        if(dot(v,v)>.081)continue;
        vec3 w=v*vec3(1.,1.39,.96);
        float peak=gauss(dt/.067)+.31*gauss((dt-.095)/.086);
        float local=fn(n*56.,5,.62);
        float len=length(w+flow(n*66.)*.019+flow(n*17.)*.031);
        float body=.056*gauss(len/.128)+.338*gauss(len/.057);
        float bolt=(gauss(len/.023)+1.16*gauss(len/.014))*(.33+.70*local);
        float scattered=body*(.16+1.31*cloud+.26*local);
        heat+=peak*max(.0,scattered+bolt*.68);
    }
    return vec3(.49,.693,1.18)*heat;
}
// Ray origin h lies at the hit on a unit sphere. Return the length to a
// cloud deck d radii higher, along v. This keeps low and high decks in
// separate view and illumination coordinates even at the crescent limb.
float heightPath(float cosV,float d){
    return sqrt(max(.0,cosV*cosV+d*(2.+d)))-cosV;
}
// Broad, wind-sheared condensing fronts travelling out of the impact
// region. The cloudiness visualizes droplets and ash suspended in the
// atmosphere. The hot vapour itself would be transparent.
float ashField(vec3 x,float altitude,vec3 centre,float age){
    vec3 m=wind(x,-1.14+.24*(t-42.9)+.067*age+.036*altitude);
    vec3 q=5.6*m;
    vec3 w=flow(q+vec3(.0,.137*age,-.73*altitude));
    vec3 billow=q+1.83*w;
    float spread=length(m-centre+.098*w);
    float front=gauss((spread-.18-.556*age-.12*altitude)*3.61);
    float cell=fn(1.71*billow-vec3(0,.61*age-1.77*altitude,0),4,.53);
    float eddy=fn(8.32*billow+.67*flow(billow*5.),4,.59);
    float cloud=.104+.26*front+.877*cell+.407*eddy;
    float mass=.17+.83*ramp(-.08,.28,fn(q*1.12+.71*w,3,.57)+.09*front+.19*eddy);
    float top=.55+.339*cell+.22*front+.199*eddy;
    return mass*ramp(.004,.478,cloud-.176)*ramp(-.10,.095,top-altitude);
}
vec3 coolingAtmosphere(vec3 behind,vec3 h,vec3 light,vec3 rd,float glow){
    float strength=ramp(44.986,45.908,t)*ramp(47.96,46.391,t);
    if(strength<.00008)return behind;
    float mu=max(0.,dot(-rd,h));
    float nol=dot(light,h);
    float zenith=ramp(-.08,.51,nol);
    float s=t-44.98;
    vec3 strike=wind(normalize(STRIKE),-1.14+.24*(44.15-42.9));
    float hot=ramp(47.04,45.722,t);
    vec3 sunlit=mix(vec3(.75,.815,.94),vec3(.96,.623,.341),hot);
    vec3 diffuse=mix(vec3(.057,.086,.166),vec3(.163,.067,.035),hot);
    vec3 night=vec3(.008,.012,.023)+hot*vec3(.051,.009,.0019);
    vec3 upward=hot*vec3(.312,.074,.018)*sat(1.9*glow);
    vec3 sum=vec3(0.);
    float trans=1.;
    float cap=heightPath(mu,.024);
    float base=heightPath(mu,.002);
    float count=quality>1.1?9.:6.;
    float stepSize=(cap-base)/count;
    float z=cap-rng()*stepSize;
    for(int i=0;i<9&&float(i)<count;i++,z-=stepSize){
        vec3 p=h-rd*z;
        float altitude=sat((length(p)-1.002)/.022);
        float rho=ashField(p,altitude,strike,s);
        if(rho<.001)continue;
        float shadow=ashField(p+light*.012,altitude+.39*max(nol,.13),strike,s);
        float lit=exp(-shadow*1.89-.42*rho);
        float a=1.-exp(-36.7*stepSize*rho*strength);
        vec3 sky=diffuse*(.43+.78*altitude);
        vec3 col=upward*(1.-.7*altitude)+mix(night,sky+sunlit*lit*(.36+.48*sat(nol)),zenith);
        sum+=trans*a*col;
        trans*=1.-a;
    }
    return behind*trans+sum;
}
// A rising equipotential cuts the same relief that held the hot seams.
// Isolated basins darken, reflect the sky, join, then deepen to cobalt.
// The thermal gate forbids an ocean over a glowing fissure.
vec3 flood(vec3 ground,vec3 h,vec3 light,vec3 rd,vec3 crust,float cooling,float elevation){
    if(t<45.39)return ground;
    // A long first rise lets the individual hollows darken before
    // the large bay opens. The second rise overtops its shallow sill.
    float rain=ramp(45.39,46.78,t);
    float fill=ramp(46.39,48.10,t);
    // Three pulses read distinctly in the time lapse. Lakes first,
    // then overspill across the sill, finally inundation of the shelves.
    float seaLevel=-.696+.272*ramp(45.39,46.42,t)+.118*ramp(46.34,46.78,t)
                   +.184*ramp(46.61,47.14,t)+.278*ramp(47.097,48.096,t);
    float meters=seaLevel-elevation;
    float water=ramp(-.011,.009,meters)*ramp(.847,.992,cooling)*ramp(.067,.53,rain);
    float shelf=exp(-17.1*max(.0,meters));
    float tideMark=gauss((meters+.032)*21.)*rain;
    float wet=rain*ramp(-.31,.004,meters)*ramp(.72,1.,cooling);
    float nol=dot(h,light);
    float cosine=max(0.,dot(-rd,h));
    float direct=sat(nol);
    float power=ramp(-.096,.365,nol);
    float swell=fn(crust*177.,4,.51);
    float ripple=fn(crust*74.+.72*flow(crust*82.),5,.55);
    // Reflecting facets have a wider distribution along the prevailing
    // wind. Patch-wise differences in wave energy break up the sun path.
    vec3 H=normalize(light-rd);
    vec3 along=normalize(cross(h,abs(h.y)<.976?vec3(.11,1.,.017):vec3(1.,.0,.0)));
    vec3 across=cross(h,along);
    vec2 slope=vec2(dot(along,H),dot(across,H))/max(.55,dot(H,h));
    vec3 curl=flow(crust*46.1);
    float lane=fn(crust*vec3(68.,221.,109.)+.71*curl,4,.548);
    float fetch=clamp(1.01+.41*lane+.32*ripple+.57*curl.z,.57,1.67);
    vec2 steep=rot(.59+.19*curl.y)*(slope+.038*curl.xy+.014*vec2(lane,ripple));
    vec2 width=steep/vec2(.032,.054)/fetch;
    float shape=dot(width,width);
    float facet=clamp(.77+.61*swell+.67*lane+.51*ripple,.084,1.76);
    float mirror=exp(-.50*shape)*facet/max(.67,fetch*fetch);
    float soft=exp(-.116*shape)*.074*(.74+.56*ripple);
    float spec=exp(-2.17*shape)*.36*facet*facet;
    float fresnel=pow(1.-cosine,4.);
    vec3 dust=vec3(.14,.084,.038)*tideMark*(.093+.907*direct);
    ground=ground*(1.-.31*wet)+dust+vec3(.19,.11,.036)*wet*mirror;
    // Mineral traces travel away from submerged ridges. Two attenuation
    // lengths keep shallow banks distinct from the offshore water column.
    vec3 bank=mix(vec3(.037,.131,.109),vec3(.014,.203,.224),fill);
    float age=clamp(t-46.52,.0,2.81);
    vec3 tide=crust*9.3+vec3(.024,-.081,.053)*age;
    vec3 current=flow(tide+.96*flow(tide*.55));
    vec3 inlet=crust*39.3+2.3*current+.20*age*curl;
    float tracer=fn(inlet+1.26*flow(inlet*.58),4,.58);
    float tongue=ramp(-.17,.41,tracer+.51*current.y+.16*lane);
    float ledge=exp(-5.87*max(.0,meters+.038*tracer));
    float trench=ramp(.02,.54,meters+.057*current.z);
    vec3 deep=mix(vec3(.0023,.048,.102),vec3(.0011,.020,.116),trench);
    vec3 shelfSea=mix(vec3(.003,.067,.137),vec3(.015,.146,.179),tongue);
    vec3 albedo=mix(deep,shelfSea,.68*ledge);
    albedo=mix(albedo,bank,sat(shelf*(.63+.27*ripple+.16*tongue)));
    albedo+=vec3(.056,.047,.021)*shelf*(1.-fill)*tongue;
    albedo*=.943+.16*ripple+.086*swell+.117*tracer;
    vec3 sky=mix(vec3(.88,.527,.284),vec3(.093,.309,.613),ramp(46.15,47.814,t));
    vec3 sunColour=mix(vec3(1.31,.63,.34),vec3(.992,1.02,1.07),ramp(.0,.53,nol));
    vec3 sea=albedo*sunColour*(.345+.655*direct);
    sea+=sky*(.113*fresnel+.018);
    sea+=vec3(1.,.745,.48)*(mirror+soft+spec);
    return mix(ground,sea*power+vec3(.0019,.0051,.013),water);
}
vec3 weatherCoordinate(vec3 p,float layer){
    float age=t-46.45;
    float longitude=2.9+.31*age;
    longitude+=(layer-.5)*(.014+.021*(age-1.54));
    return wind(normalize(p),longitude);
}
vec3 cloudDecks(vec3 ground,vec3 h,vec3 light,vec3 rd){
    float rain=ramp(46.589,48.28,t);
    if(rain<.00001)return ground;
    float dotL=dot(h,light);
    float lit=sat(dotL);
    float cosT=max(0.,dot(-rd,h));
    float power=ramp(-.091,.48,dotL);
    vec3 low=weatherCoordinate(h-heightPath(cosT,.0037)*rd,.0);
    vec3 top=weatherCoordinate(h-heightPath(cosT,.013)*rd,1.);
    vec3 reflectance=mix(vec3(1.13,.636,.399),vec3(.977,1.017,1.067),ramp(46.317,48.04,t));
    float fog=textureLod(plate,latlong(low),.0).x;
    float high=textureLod(plate,latlong(top),.0).x;
    float carving=fn(top*168.+flow(top*23.)*4.9,5,.60);
    float scallop=fn(low*42.+2.9*flow(low*23.),5,.6);
    float torn=fn(low*201.,4,.55);
    float line=fn(low*6.4+1.05*flow(low*4.1),5,.54);
    float field=rain+.29*line;
    float cumulus=ramp(.106,.91,field);
    float cirrus=ramp(.09,.815,rain+.25*scallop);
    high=ramp(.273,.831,high+.171*carving+.074*scallop-.131*(1.-rain));
    high*=cirrus;
    fog=sat(fog+fog*(1.-fog)*(.812*torn+.64*scallop));
    fog=sat(fog*1.03)*cumulus;
    // Project from ground toward the sun through both cloud decks.
    // The ground shadow, lit towers and visible edge drift independently.
    float ln=max(.13,dotL);
    vec3 lower=weatherCoordinate(h+heightPath(ln,.0037)*light,.0);
    vec3 upper=weatherCoordinate(h+heightPath(ln,.013)*light,1.);
    float shadow=textureLod(plate,latlong(lower),1.06).x*cumulus;
    shadow=.419*shadow+.581*textureLod(plate,latlong(upper),1.56).x*cirrus;
    float tower=textureLod(plate,latlong(top+.0047*wind(light,2.9+.31*(t-46.45))/ln),.57).x;
    float face=ramp(-.29,.43,high-tower+.23*carving+.095*scallop);
    vec3 under=vec3(.59,.657,.811)*(.584+.618*lit)*(.88+.296*torn+.21*(fog-shadow));
    under*=.718+.233*face+.182*carving;
    vec3 occludedSky=mix(vec3(1.0),vec3(.28,.36,.51),sat(shadow*1.28));
    vec3 colour=ground*occludedSky;
    vec3 sky=vec3(.006,.009,.023)*(.54+.58*scallop);
    colour=mix(colour,under*power*reflectance+sky,fog);
    vec3 towers=mix(vec3(.163,.294,.491),vec3(1.12,1.116,1.08),.125+.87*face)*(.39+.65*lit)*(.843+.242*carving);
    colour=mix(colour,towers*power*reflectance+sky,high*.847);
    colour+=vec3(.163,.226,.275)*power*ramp(.74,.96,fog)*gauss(carving*5.)*high*face;
    return colour+intracloud(low,fog)*ramp(46.62,47.42,t);
}
vec3 scene(vec2 xy){
 float a=t-37.5;
 float plunge=E(38.26,42.83,t);
 float transit=E(40.95,43.87,t);
 float heat=E(43.85,44.29,t);
 float cool=ramp(44.83,47.98,t);
 float landing=pow(sat((t-47.43)/2.36),2.39);
 float reentry=E(48.38,49.73,t);
 float dFade=1.-E(41.82,44.11,t);
 vec3 obs,rd,skyD;
 diskCamera(xy,obs,rd,skyD);
 vec3 col=spaceBehind(skyD,rd,transit);
 if(dFade>.001)col=diskLight(rd,obs,col,dFade,xy);
 if(t<40.48)return col;
 // The camera locks to one growing body, and the disk vanishes as time advances.
 vec2 place=mix(vec2(1.23,-.30),vec2(.07,-.035),ramp(40.49,43.46,t));
 place+=vec2(-.16,.01)*E(44.03,47.39,t);
 place+=vec2(.044,-.018)*E(44.13,45.16,t);
 place*=1.-reentry;
 float sz=.011+.32*pow(sat((t-40.45)/3.07),2.);
 sz+=.068*E(43.60,45.72,t);
 // Projected radius. Join the early quadratic approach to the slower
 // post-impact approach in one C2 segment. Its slope stays positive.
 if(t>42.38&&t<44.55){
    float u=(t-42.38)/2.17;
    sz=.1374701+u*(.28439389+u*(.15987948+u*(-.43237715+
         u*(.22463734-.01557188*u))));
 }
 sz*=exp(landing*4.20);
 vec3 ro=vec3(0.,0.,sqrt(1.+1./(sz*sz)));
 vec3 ray=normalize(vec3(rot(reentry*.124)*xy-place,-1.));
 ray.yz=rot(reentry*(atan(sz)-.139))*ray.yz;
 if(t>48.){
    float h=acos(clamp(-ray.z,-1.,1.))-atan(sz);
    float haze=E(48.94,49.59,t);
    vec3 zenith=mix(vec3(.56,.24,.102),vec3(.046,.141,.29),ramp(-.03,.42,h));
    col+=mix(vec3(.057,.172,.31),vec3(.36,.255,.21),haze)*gauss(h/(.014+.099*haze))*reentry;
    col+=zenith*haze;
    float u=gauss(length(xy-vec2(-.34,.274))*2.28);
    col+=vec3(1.,.64,.24)*u*haze;
 }
 float limb=length(cross(ro,ray));
 float planet=sphere(ro,ray,1.).x;
 vec3 sun=normalize(mix(vec3(-.84,.42,-.34),vec3(-.75,.49,.42),cool));
 vec3 impactPoint=normalize(STRIKE);
 float time=t-44.15;
 float blast=gauss((time-.21)/.68)*ramp(-.04,.055,time);
 float age=t-44.133;
 vec3 normalHit=normalize(ro+planet*ray);
 planet=collision(ro,ray,age,planet,normalHit);
 float rr=length(cross(impactPoint-ro,ray));
 if(planet<1e3){
    vec3 nrm=normalize(ro+planet*ray);
    float hitdist=length(nrm-impactPoint);
    vec3 m=crustSpace(nrm);
    float elevation=t>44.21?hypsometry(m)*ramp(44.21,44.65,t):0.;
    float warmth=boundary(m)+.436*fn(m*17.,4,.54);
    float rimTemperature=gauss((hitdist-.36)*2.62);
    float regional=.413*elevation-.57*warmth-.189*rimTemperature;
    // Surface freeze advances unevenly. With actual topography, bare
    // basalt outcrops have time to catch light before the basins fill.
    float freeze=ramp(44.979,46.862,t+regional+.18*m.y);
    // Retreat along the rock profile instead of opening an entire lake
    // in the instant its floor goes below a single temperature.
    float poolDepth=ramp(-.255,-.577,elevation);
    float watershed=poolDepth*(.626-.206*warmth+.13*m.y);
    float frozenBed=ramp(45.30,46.748,t+watershed);
    freeze=max(freeze,frozenBed*ramp(-.14,-.297,elevation));
    vec3 cliff=normalHit;
    if(freeze>.00025)cliff=uplift(nrm,m,elevation);
    vec3 rockface=basalt(nrm,normalHit,sun,ray,freeze,blast,hitdist,elevation,cliff);
    vec3 surface=flood(rockface,nrm,sun,ray,m,freeze,elevation);
    col=cloudDecks(surface,nrm,sun,ray);
    col=coolingAtmosphere(col,nrm,sun,ray,luma(rockface));
    float tangent=1.-sat(dot(nrm,-ray));
    float side=sat(dot(nrm,sun));
    float day=ramp(-.413,.081,dot(nrm,sun));
    // Shorter wavelengths become visible along a longer slant path as
    // the dusty steam envelope thins to a blue atmospheric limb.
    vec3 scatter=mix(vec3(.302,.124,.044),vec3(.021,.117,.254),ramp(45.75,47.87,t));
    float steam=ramp(44.95,45.94,t)*ramp(47.88,46.59,t);
    float clear=ramp(46.82,48.05,t);
    col+=scatter*pow(tangent,2.26)*(.88*clear+.451*steam)*(.194+.813*day);
    col+=vec3(.014,.024,.048)*day*clear+vec3(.001,.002,.004)*clear;
    vec3 hazeSky=vec3(.39,.26,.22)+vec3(.53,.27,.094)*gauss((xy.x+.30)*3.3);
    col=mix(col,hazeSky,.82*reentry*pow(tangent,2.1));
    vec3 fire=mix(vec3(.42,.081,.021),vec3(.63,.302,.099),ramp(44.919,46.54,t));
    vec3 edge=mix(fire,vec3(.131,.454,.876),ramp(45.99,47.67,t));
    col+=edge*pow(tangent,3.)*(.10+.95*side);
 }
 float steamHaze=ramp(44.95,46.14,t)*ramp(47.993,46.25,t);
 float decline=mix(31.,92.,cool)*(1.-.336*steamHaze);
 float air=(1.-.95*blast*gauss(rr*1.96))*exp(-max(.0,limb-1.)*decline)*ramp(.986,1.012,limb);
 vec3 hazeGlow=mix(vec3(.64,.075,.01),vec3(.67,.31,.128),ramp(44.89,46.24,t));
 hazeGlow=mix(hazeGlow,vec3(.12,.46,1.),ramp(46.1,47.65,t));
 col+=hazeGlow*air*(1.-.97*reentry)*(.069+.82*sat(dot(sun,normalize(cross(cross(ray,ro),ray)))));
 // Extend the impactor's trajectory beyond the field of view. Its
 // transverse acceleration joins continuously to the terminal approach.
 vec3 other=impactPoint+vec3(-.88,.40,.48)*(-time*1.98+.15);
 float lead=max(0.,43.51-t);
 other.xy+=vec2(-3.67,2.29)*lead*lead;
 float moon=sphere(ro-other,ray,.184*(1.-.73*E(.014,.27,time))).x;
 if(moon<planet&&moon<1e3&&time<.32&&t>42.85){
    vec3 nrm=normalize(ro+moon*ray-other);
    col=planetoid(nrm,ray,sun,normalize(-other),time);
 }
 if(age>0.&&age<2.857){
    float behind=(time<.32)?min(planet,moon):planet;
    fragments(col,behind,ro,ray,age,sun);
    col=excavation(col,ro,ray,behind,age);
 }
 float first=gauss((age-.095)/.215)*ramp(-.027,.078,age);
 col+=first*vec3(3.46,2.48,1.19)*exp(-rr*8.8);
 col+=vec3(.74,.225,.041)*blast*exp(-rr*5.3);
 return col;
}
