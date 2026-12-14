#version 430
#include "rays"
uniform vec3 seaOrigin;
uniform int level;
uniform sampler2D creatures;
uniform sampler3D noiseTex;
uniform float swimClock;
in vec3 posWorld,localPos;
in vec2 uv;
flat in int part;
flat in vec3 gene;
flat in float life;
out vec4 result;
const float PI=3.14159265,TAU=6.28318531;
float sq(float x){return x*x;}
float g(float x){return exp(-x*x);}
float field(vec3 p){return textureLod(noiseTex,(p+.50)/128.,0.).x-.5;}
float tissue(vec3 p){return field(p)+.57*field(2.31*p.zxy+7.)+.27*field(5.14*p.yzx+1.3)+.143*field(11.51*p);}
float pulseLine(float val,float w,float dx){return g(val/(w+dx))*(w/(w+.6*dx));}
void main(){
 float t=swimClock;
 vec3 D=posWorld-seaOrigin;
 float depth=length(D);
 vec3 ray=normalize(D);
 vec3 N=normalize(cross(dFdx(posWorld),dFdy(posWorld)));
 if(dot(N,ray)>.0)N=-N;
 if(t<6.18){
   float limit=texelFetch(creatures,ivec2(gl_FragCoord.xy),0).a;
   if(limit>.03&&depth>limit)discard;
 }
 float q=clamp(abs(dot(N,ray)),.0,1.);
 float rim=pow(1.-q,2.9);
 vec3 K=normalize(vec3(-.428,.87,-.32));
 float cool=clamp(.41+.55*dot(N,K),.0,1.);
 float frost=pow(max(.0,dot(reflect(ray,N),K)),62.);
 float a=TAU*uv.x;
 float s=uv.y;
 float tissue1=tissue(localPos*19.+gene*19.);
 float grain=tissue(localPos*106.+.53*tissue1);
 float cyan=.53+.45*sin(15.*gene.y+7.5*gene.z);
 bool mainBell=level==2;
 float strength=mainBell?1.:level==1?.73:.42;
 float light=mainBell?.965:mix(.42,.91,gene.z);
 vec3 crystal=mix(vec3(.033,.35,.59),vec3(.14,.378,.645),cyan);
 vec3 opal=mix(vec3(.23,.93,1.18),vec3(.319,.545,1.04),gene.y);
 vec3 gold=mix(vec3(.84,.172,.22),vec3(1.08,.465,.126),gene.x);
 float change=smoothstep(5.16,7.79,t);
 float front=g((t-5.11-.31*(posWorld.x-1.)-.178*(posWorld.z+10.)+.18*(posWorld.y+5.)-.07*s)*4.1);
 if(mainBell)front=g((t-6.11+.48*s-.18*localPos.x)*5.);
 vec3 C=vec3(.0);
 float tau=0.;
 float edge=1.;
 if(part<=1){
    // Parent canals bifurcate three times. Edge coordinates include the
    // local derivative so fine branches do not turn to static white lines.
    vec2 unit=vec2(cos(a),sin(a));
    float arc=8.*a/PI;
    float wv=.089*tissue(vec3(unit*6.7,s*4.51)+gene*46.);
    float angle=arc+.043*sin(16.*a+5.*s)+.108*sin(6.*a+s*6.2)+wv+.016*grain;
    float ds=max(.001,min(.139,abs(dFdx(angle))+abs(dFdy(angle))));
    float x=abs(fract(angle+.5)-.5);
    float branch=abs(x-.205*smoothstep(.18,.48,s+.025*tissue1));
    float fork=abs(branch-.116*smoothstep(.39,.72,s+.19*wv));
    float child=abs(fork-.053*smoothstep(.62,.872,s+.36*wv));
    float m=pulseLine(child,.008+.007*(1.-s),.45*ds);
    float h=pulseLine(fork,.018,.52*ds);
    float broad=pulseLine(branch,.039,.29*ds);
    float grand=g((x+.025*tissue1)/.018)*.41;
    float channels=(m+.47*h+.24*broad+grand)*smoothstep(.13,.264,s);
    float bead=pow(.5+.5*cos(42.*a+1.4*grain+.23*sin(103.*a)),7.);
    float margin=g((s-.943+.008*tissue1)/.032);
    float rimCanal=g((s-.915)/.008);
    float collar=g((s-.978)/.022);
    float glade=g((s-.264+.037*sin(4.*a+.21))/.057);
    float waves=g((t-5.91-.59*s+.19*tissue1-.17*gene.z)*6.);
    float cloudMark=tissue(vec3(unit*4.38,s*3.4)+1.73*gene);
    float freckles=smoothstep(.25,.53,grain);
    float cellular=g((tissue1+.136*grain)*21.);
    vec3 tracer=mix(opal,vec3(1.21,.85,.62),.47*waves+front*.34);
    vec3 vascular=tracer*channels*(.19+.75*front+.136*grain+.098*tissue1);
    float shallow=1.-.35*float(part);
    float stroke=sin(8.*a+.39*cloudMark+.33*tissue1);
    float braid=pulseLine(abs(stroke)-.073,.044,.46*ds);
    float pocket=g((s-.357-.10*sin(4.*a)+.016*grain)/.023);
    float surround=g((s-.145+.041*cos(4.*a+2.4)+.024*tissue1)/.068);
    float spicule=pow(smoothstep(.24,.672,grain+.132*cloudMark),3.);
    float border=smoothstep(.65,.953,s);
    float lace=g((tissue1-.153+.17*grain)*21.);
    float fold=g((s-.681+.092*sin(8.*a+.083*tissue1))/.183);
    vec3 irid=crystal*(.065+.53*rim+.061*cool)*(.82+.41*cloudMark+.19*tissue1);
    irid+=opal*((.002+.048*rim)*cellular+.029*freckles+.15*frost);
    irid+=tracer*(margin*(.10+.19*bead)+.36*rimCanal+.21*collar+.084*glade);
    irid+=opal*(.088*rim+.29*pow(1.-q,10.));
    irid+=opal*(.052*pocket+.024*surround+.14*braid*fold+.021*cellular+.065*border*lace);
    irid+=mix(crystal,vec3(.291,1.24,1.46),front)*(.121*spicule+.081*cloudMark*border+.044*surround*lace)*(1.+1.5*waves);
    irid+=vec3(.048,.55,.49)*front*(.112+.96*spicule+.54*g((s-.92)/.056));
    vec3 deep=mix(crystal,gold,(mainBell?.54:.27)*change);
    irid+=deep*(.09*glade+.004+.076*front)*(.56+.81*freckles);
    if(mainBell){
       irid+=gold*change*change*(.184*channels+.011+.16*rim+.082*glade+.085*pocket+.125*surround)*(.71+.89*freckles);
       irid+=vec3(.031,.045,.048)*g((s-.19)/.32)*smoothstep(7.13,7.76,t);
    }
    float gland=pulseLine(child-.032,.0034,.31*ds)*smoothstep(.28,.71,s);
    float tissueFine=tissue(localPos*243.+gene*19.+.91*tissue1);
    float digit=g((s-.771-.112*sin(8.*a-.21)+.023*tissue1)*17.);
    float threads=g((grain-.36*tissue1+.22*tissueFine)*29.);
    float sacks=g((s-.292+.044*sin(a*4.)+.011*tissue1)*42.);
    float mucous=pow(.5+.5*cos(183.*s+1.68*tissue1+1.57*grain),7.)*border;
    irid+=opal*(.037*gland+.056*digit*threads+.074*sacks+.071*mucous*rim);
    irid+=mix(opal,gold,.61*change)*(.051*threads+.121*margin*freckles)*(.68+.54*tissueFine);
    C=(irid+.57*vascular)*shallow;
    tau=.104+.28*rim+.041*channels+.021*grain+.13*margin;
 }else if(part==2){
    float drops=.4+.64*sq(sin(137.*a+2.*tissue1));
    C=(opal*.25+vec3(.183,.28,.34))*drops*(.53+.37*rim+.49*front);
    tau=.27;
 }else if(part<=6){
    float w=uv.x;
    float pin=sin(PI*w);
    float neck=.61+.71*sq(cos(3.1415*s));
    float line=.52+.48*sin(166.*w+.51*grain+7.*s);
    float vein=.22+.78*g((s-.5-.068*sin(14.*w))/.075);
    vec3 colour=mix(opal,gold,(mainBell?.79:.46)*(.71+.23*sin(3.5*w+1.62)));
    C=colour*(.136+.16*rim+.097*front)*neck*(.72+.27*line+.29*grain+.41*vein);
    C+=opal*(.21*g(s/.066)+.089*g((1.-s)/.103))*(.58+.74*tissue1);
    tau=.064+.13*rim;
 }else if(part<=10){
    float sleeve=g((.5-uv.x)/.52);
    vec3 pearl=mix(vec3(.92,.39,.154),vec3(1.0,.729,.469),.25+.49*sleeve);
    if(!mainBell)pearl=mix(opal,pearl,gene.z*.76);
    float sac=smoothstep(.13,.64,grain+.54*tissue1);
    float gran=g((tissue1+.27*grain-.11)*17.);
    C=pearl*(.175+.232*cool+.34*rim+.57*front)*(.223+1.02*sac+.63*sleeve+.74*tissue1+.14*gran)*(.51+.64*sleeve);
    C+=opal*(.026+.05*rim)*gran;
    tau=.33+.17*rim;
 }else{
    C=opal*(.29+.154*tissue1)*(.9-.67*uv.x);
    tau=.108;
 }
 float pass=life*exp(-.158*max(.0,depth-1.))*strength;
 C*=mix(vec3(1.),vec3(.31,.81,1.05),smoothstep(.61,5.,depth));
 C*=light*(.69+.44*cool+.27*front);
 float flux=waveLight(posWorld);
 float transmitted=.5+.5*max(.0,-dot(K,N));
 C*=.72+.28*min(3.3,flux);
 C+=vec3(.093,.184,.203)*frost*flux*transmitted*strength;
 C*=(.75+.23*gene.x);
 C=max(vec3(0.),C);
 result=vec4(C*pass,tau*pass);
}
