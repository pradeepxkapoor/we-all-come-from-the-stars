// At the end of the pullback the low, oblique Milky Way and the coastal
// shelf bracket the observer. All lengths are now metres.
#include "observer"
#include "projection"
#include "visitor"
#include "swell"
vec3 nightSky(vec3 d){
 vec3 skyLight=galactic(d)+visitor(d,filmTime-81.86);
 float h=max(.0,d.y);
 float haze=exp(-h*7.);
 float airmass=ramp(.0,.344,h);
 float c=dot(d,normalize(vec3(-.46,-.11,-.91)));
 vec3 grad=mix(vec3(.016,.042,.066),vec3(.00062,.0021,.0071),ramp(.0,.78,h));
 vec3 clouds=vec3(d.xz,.003*t)/(h+.058)*1.64;
 float wind=f5(clouds+flow(clouds*.4)*.76);
 float fringe=ramp(-.14,.58,wind)*haze;
 vec3 air=vec3(.16,.055,.018)*haze*haze*pow(max(.16,c),4.);
 air+=vec3(.018,.034,.068)*haze+vec3(.0065,.013,.016)*fringe;
 skyLight*=.32+1.06*airmass;
 // The lower cloud sheet receives the warmer horizon light,
 // while high streaks stay cold in the valley of the Milky Way.
 vec3 cirrus=d/max(.069,.153+h)+vec3(.002*t,.0,.0083*t);
 vec3 coord=vec3(cirrus.x*2.7+cirrus.z*.67,cirrus.z*9.2,cirrus.y*11.7);
 float sheet=fn(coord+.89*flow(cirrus*3.2),6,.61);
 float thin=ramp(.124,.72,sheet)*gauss((h-.137)/.128);
 float lip=gauss((h-.082+.037*sheet)*29.);
 vec3 scatter=mix(vec3(.079,.037,.029),vec3(.042,.073,.109),ramp(.04,.19,h));
 air+=thin*scatter*(.62+.49*lip);
 vec3 col=grad+skyLight*(1.-.91*fringe)*(1.-.76*thin)+air;
 return col*(1.-.33*fringe);
}
float blade(vec2 p){
 vec3 q=vec3(p*.41,.7);
 float r=length(p*vec2(.69,1.21));
 float base=-.138*(r-.63)*ramp(.50,3.,r)-.61*max(.0,-p.y-.58);
 base+=.17*p.x*ramp(1.2,4.,r);
 float m=fn(q*2.2,4,.52);
 m+=.42*abs(f3(q*6.2));
 m+=.25*fn(q*18.3,3,.47);
 float h=base+(.49*m-.04)*ramp(.21,1.82,r);
 h+=.027*fn(q*36.7,4,.53)+.010*abs(f3(q*111.));
 return h;
}
vec3 rock(vec3 p,vec3 d){
 vec2 x=p.xz;
 vec2 e=vec2(.008,0);
 float h=blade(x);
 vec3 N=normalize(vec3(h-blade(x+e),e.x,h-blade(x+e.yx)));
 vec3 light=normalize(vec3(-.51,.41,-.62));
 float crack=fn(p*14.,5,.53);
 float detail=fn(p*73.,4,.55);
 float l=sat(.12+.81*dot(N,light));
 float shadow=1.;
 for(int i=1;i<=5;i++){
    float a=float(i)*.114;
    shadow*=1.-.72*ramp(.0,.15,blade(x+a*light.xz)-p.y-light.y*a);
 }
 vec3 col=vec3(.0020,.00305,.0047)*(.38+.68*N.y+.29*crack);
 col+=vec3(.011,.019,.023)*l*l*shadow*(.49+.42*crack+.48*detail);
 col*=.95-.49*gauss(length(x*vec2(1.,1.42))*2.);
 // Basalt wet with spray. Surface water gathers in depressions.
 float flake=fn(p*205.+3.7*flow(p*51.),3,.54);
 float wet=ramp(.032,-.14,h-.057*crack)*ramp(.39,.941,N.y);
 vec3 wetN=normalize(mix(N,vec3(.0,1.,.0),.82*wet)+(.062+.036*detail)*flow(p*98.));
 vec3 bounce=reflect(d,wetN);
 float spec=ramp(-.535,.44,bounce.y)*pow(1.-sat(-dot(wetN,d)),3.);
 vec3 tint=vec3(.061,.088,.141)+.87*galacticFocus(bounce,4.35);
 col+=shadow*spec*tint*(.105+.69*wet)*(.26+.54*sat(flake+.56));
 col*=.94+.16*flake;
 return col;
}
// The surface is 3.81 m below the basalt ledge. Survey the same
// drowned valley for the skyline, the reflection and shoaling water.
uniform sampler2D terrainCache;
float fjord(vec2 xz){
 float r=length(xz);
 if(r<23.01)return -12.;
 float a=atan(xz.x,-xz.y);
 return textureLod(terrainCache,vec2(.5+a/TAU,log(r/23.)/5.16),0.).x;
}
float coastShadow(vec3 p,vec3 dir){
 float shadow=0.;
 float dist=12.41;
 for(int i=0;i<min(11,int(R.y));i++){
    vec2 xz=p.xz+dir.xz*dist;
    float h=fjord(xz);
    shadow=max(shadow,ramp(-.065,.045,h/dist-dir.y)*exp(-.00197*dist));
    dist*=1.577;
 }
 return shadow;
}
float curl(vec2 x){
 return f3(vec3(x*.43+vec2(.371*t,-.19*t),t*.089));
}
// In the sheltered valley ocean swell has lost much of its energy.
// Evaluate the same animated bands as the plunge. The screen footprint is
// a long ellipse, so filter surface slopes separately along the view ray.
float coastSq(float x){return x*x;}
vec4 eveningSea(vec2 x,vec2 longAxis,float footprint){
    float phase=fract(filmTime*24.);
    vec2 uv=x+vec2(-8.42,26.17);
    vec4 water=vec4(0.);
    for(int j=0;j<3;j++){
       float stepM=oceanSpan[j]/1024.;
       float lod=clamp(log2(.29*footprint/stepM),0.,9.);
       float damp=1.-ramp(.037,.71,footprint/oceanSpan[j]);
       if(damp<.001)continue;
       vec4 v=seaBand(uv,j,phase,lod);
       v=.5*v+.25*(seaBand(uv+longAxis,j,phase,lod)+seaBand(uv-longAxis,j,phase,lod));
       float amp=j==0?.253:(j==1?.304:.341);
       water+=v*(damp*amp);
    }
    return water;
}
// Match the sky visitor's time, direction, colour and breakup, and integrate
// its pinprick reflection over a small Beckmann distribution of unresolved slopes.
vec3 visitorOnSea(vec3 d,vec3 N,float footprint){
    float e=filmTime-81.86;
    if(e<=.0||e>=1.40)return vec3(0.);
    float u=e/1.18;
    float head=1.18*u-.18*u*u;
    float life=E(.0,.23,head)*(1.-E(.84,1.01,head));
    vec3 z=vec3(-sin(.422),tan(.266),-cos(.422));
    vec2 px=mix(vec2(.751,.439),vec2(-.044,.004),head);
    vec3 lamp=normalize(aim(vec3(0.),z)*vec3(px-vec2(.186,0.),.849));
    vec3 halfway=normalize(lamp-d);
    float sigma=.037+.029*ramp(.18,4.,footprint);
    vec2 delta=(halfway.xz-N.xz)*vec2(1.39,.92);
    float weight=exp(-dot(delta,delta)/(sigma*sigma));
    float split=gauss((head-.649)/.033);
    vec3 trail=mix(vec3(.46,.98,1.),vec3(1.,.61,.30),ramp(.36,.99,head));
    return weight*life*(.59+split*1.72)*trail*.127;
}
vec3 sea(vec3 o,vec3 d){
 float dist=(-3.81-o.y)/min(-.000001,d.y);
 vec3 p=o+d*min(dist,2700.);
 float footprint=dist*dist/(max(R.y,300.)*4.85);
 vec2 along=.31*footprint*normalize(d.xz);
 vec4 water=eveningSea(p.xz,along,footprint);
 float roll=ramp(.009,.17,-d.y);
 float delta=water.z/max(-.38,min(-.082,d.y));
 p+=d*delta*roll;
 water=eveningSea(p.xz,along,footprint);
 vec2 x=p.xz;
 float v=f3(vec3(x*.061,.062*t));
 float sheltered=f3(vec3(x*.22+vec2(.19*t,-.15*t),1.2));
 float shelter=sat(.61-.61*v-.26*sheltered);
 float quiet=1./(1.+.18*footprint);
 vec2 slope=-water.xy*vec2(.91,1.19)*(.72+.77*shelter);
 vec3 N=normalize(vec3(slope.x,1.,slope.y));
 vec3 spec=reflect(d,N);
 float nv=sat(dot(-d,N));
 float cosT=sqrt(.438+.562*nv*nv);
 float fresnel=.5*(coastSq((nv-1.334*cosT)/(nv+1.334*cosT))+coastSq((1.334*nv-cosT)/(1.334*nv+cosT)));
 vec3 spread=normalize(vec3(spec.x,max(.015,spec.y),spec.z));
 vec3 glow=galacticFocus(spread,mix(5.65,2.16,quiet));
 float angle=dot(spread,normalize(vec3(-.57,.058,-.814)));
 float horizon=pow(sat(angle),18.);
 float horizonFog=exp(-5.9*spread.y);
 vec3 air=mix(vec3(.023,.044,.078),vec3(.113,.065,.057),horizon*horizonFog);
 vec3 reflected=air+.79*glow;
 float blocked=dist<870.?coastShadow(p,spread):.0;
 float crease=pow(sat(dot(spread,normalize(vec3(-.523,.102,-.846)))),121.);
 vec3 gleam=vec3(.242,.163,.144)*crease*(.41+.56*shelter)*quiet;
 float floorH=fjord(x);
 float shoal=dist<570.?ramp(-4.,.25,floorH+.84*water.z+.19*v):.0;
 vec3 col=mix(vec3(.0011,.0032,.006),vec3(.0014,.011,.016),shoal);
 float mask=ramp(-.061,.077,spec.y)*ramp(-.03,.08,nv);
 col+=fresnel*(.24+.48*mask)*(reflected+gleam+visitorOnSea(d,N,footprint))*(1.-.87*blocked);
 float lace=ramp(-.14,.36,sheltered+.24*curl(x)+water.w*.73);
 float foam=.57*shoal*lace+.26*lace*ramp(.089,.14,water.z);
 col+=vec3(.075,.111,.148)*quiet*foam;
 vec3 fog=mix(vec3(.039,.056,.079),vec3(.12,.063,.048),horizon*.83);
 float mist=(1.-exp(-.00259*dist));
 return mix(col,fog,.71*mist);
}
vec3 terrainSky(vec3 o,vec3 d){
 vec3 ro=o+vec3(.0,3.81,.0);
 float maxDist=d.y>=0.?2380.:min(2380.,-ro.y/d.y+.10);
 if(d.y>.264||maxDist<27.)maxDist=.0;
 float len=26.;
 vec3 v=ro+d*len;
 bool land=false;

 for(int j=0;j<min(53,int(R.y));j++){
    if(len>maxDist)break;
    v=ro+d*len;
    float h=fjord(v.xz);
    if(v.y<h){
        land=true;
        break;
    }
    len*=1.093;
 }
 if(!land)return d.y>=.0?nightSky(d):sea(o,d);
 float lo=len/1.093;
 for(int i=0;i<min(7,int(R.y));i++){
    float mid=.5*(lo+len);
    vec3 p=ro+d*mid;
    if(p.y<fjord(p.xz))len=mid;
    else lo=mid;
 }
 vec3 p=ro+d*len;
 float e=.067+.00122*len;
 vec2 b=vec2(e,0.);
 vec3 diff=vec3(.0);
 for(int i=0;i<min(4,int(R.y));i++){
   vec2 stepX=i<2?b:b.yx;
   float s=i%2==0?-1.:1.;
   diff.xz-=stepX*s*fjord(p.xz+stepX*s);
 }
 diff.y=2.*e*e;
 vec3 N=normalize(diff);
 vec3 wind=normalize(vec3(-.32,.214,-.83));
 float key=.14+.86*sat(dot(N,wind));
 float fill=.22+.78*sat(dot(N,vec3(.26,.87,.37)));
 float horizon=pow(max(.01,dot(d,normalize(vec3(-.58,.016,-.812)))),17.);
 vec3 sh=vec3(.0011,.0023,.0049)+vec3(.005,.008,.015)*fill*fill+vec3(.018,.016,.021)*key*key;
 vec3 r=vec3(p.xz*.245,p.y*.29);
 float vein=abs(f3(r));
 sh*=.74+.36*ramp(.012,.148,vein)+.15*f3(r*2.5);
 float foot=ramp(2.,.0,p.y);
 float surf=foot*(.55+.43*curl(p.xz));
 sh+=vec3(.032,.044,.071)*surf;
 vec3 mist=mix(vec3(.055,.073,.103),vec3(.151,.084,.076),horizon*.84);
 float cover=1.-exp(-.00124*len*exp(-p.y*.0041));
 sh=mix(sh,mist,.93*cover);
 sh+=vec3(.011,.016,.022)*exp(-p.y*.188)*(.68+.39*f3(r*.28));
 return sh;
}
vec3 scene(vec2 p){
 float u=departure();
 float travel=retreat(u);
 float r=dolly(u);
 float y=mix(1.666,1.015,E(.075,.78,travel));
 float yaw=mix(.0,.422,E(.04,.75,u));
 vec3 o=vec3(sin(yaw)*r,y,cos(yaw)*r);
 float tilt=mix(-.024,.266,E(.18,.93,travel));
 vec3 look=vec3(-sin(yaw),tan(tilt),-cos(yaw));
 mat3 M=aim(o,o+look);
 float focal=mix(1.08,.849,travel);
 vec3 d=M*normalize(vec3(p-vec2(mix(.185,.186,travel),.0),focal));
 float perspective=E(76.423,77.21,t);
 vec3 firstO=o,firstD=d;
 if(perspective<1.){
    vec3 filmOrigin=portraitOrigin(p,o.z);
    firstO=mix(filmOrigin,o,perspective);
    firstD=normalize(mix(vec3(0.,0.,-1.),d/max(.12,-d.z),perspective));
 }
 float dist=10000.;
 vec3 col=vec3(.0);
 bool covered=observer(firstO,firstD,dist,col);
 if(!covered){
    col=terrainSky(o,d);
    if(t<78.12)col=mix(duskPortrait(p),col,E(76.54,78.12,t));
 }
 if(d.y<.11){
    float u=max(.002,(o.y-.68)/max(-d.y,.01)*.32);
    for(int i=0;i<190&&u<min(26.,dist);i++){
       vec3 pos=o+d*u;
       float phi=pos.y-blade(pos.xz);
       if(phi<.0037){
          col=rock(pos,d);
          break;
       }
       u+=min(1.5,max(.004,.49*phi));
    }
 }
 float v=E(81.18,82.47,t);
 return col*(1.-v)*(1.-v);
}
