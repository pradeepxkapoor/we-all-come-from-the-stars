#version 430
// Articulated strip surfaces, indexed and instanced. Local +z points
// towards the mouth. Mesh coordinates follow the skin through each bend.
in vec3 grid;
uniform vec2 R,jitter;
uniform vec3 seaOrigin,rayCentre;
uniform mat3 seaBasis;
uniform float seaLens,swimClock;
struct Agent {vec4 pos;vec4 vel;};
layout(std430,binding=7) readonly buffer Tracks {Agent fish[];};
out vec3 world,obj;
out vec2 st;
flat out int kind;
flat out float seed;
out vec3 axisW;
out vec3 smoothN;
out vec3 tint;
const float PI=3.14159265,TAU=6.28318531;
float sq(float a){return a*a;}
float bell(float a){return exp(-a*a);}
mat2 rot(float a){return mat2(cos(a),sin(a),-sin(a),cos(a));}
vec3 minnow(float u,float v,int part,float k,float speed){
 float a=v*TAU;
 float z=.5-.837*u;
 float l=.001+.115*pow(max(.0,sin(PI*pow(u,.735))),.68);
 l*=.83+.33*u; l+=.022*smoothstep(.69,.99,u);
 float x=l*.574*cos(a);
 float y=l*sin(a)+.018*sin(u*PI);
 if(part==1){ // fork in caudal
    float r=v*2.-1.;
    z=-.312-u*(.101+.092*abs(r));
    x=.0;y=.129*r*mix(.19,1.,u);
 }
 if(part==2){
    z=.080-.252*u-v*.08;
    y=.087-.037*u+.096*v*sin(PI*pow(u,.75));x=0.;
 }
 if(part==3){
    z=-.127-.17*u;
    y=-.04-.06*v*sin(PI*u);x=0.;
 }
 if(part==4||part==5){
    float side=part==4?1.:-1.;
    z=.237-.172*u-.072*v;
    y=-.002-.048*v-.027*u;
    x=(.032+.086*v*sin(PI*u))*side;
 }
 obj=vec3(x,y,z);
 float g=(.5-z);
 float clock=TAU*(2.07+.88*k+.59*speed)*swimClock+TAU*k*47.1;
 float side=.114*g*g*sin(clock-6.6*g)+.021*sin(clock+.3);
 z+=.047*g*g*(1.-cos(2.*clock-13.2*g));
 x+=side;
 return vec3(x,y,z);
}
vec3 manta(float u,float v,int part,int who,float ph){
 float s=u*2.-1.;
 float a=v*TAU;
 float w=abs(s);
 float x=2.80*s;
 float front=1.025-.074*w-.74*pow(max(.0,w-.125),.76)-.92*w*w;
 float back=-.405-.90*exp(-13.7*w*w)-.34*w;
 back=mix(back,front,smoothstep(.935,1.,w));
 float z=mix(back,front,.5+.5*cos(a));
 float body=.208*bell(w*4.46)+.073*pow(1.-w,.73)+.012;
 float y=sin(a)*body;
 float side=part%2==0?1.:-1.;
 if(part==11){ // trailing filament and base
    z=-1.04-2.83*u;
    float rad=.010+.087*exp(-18.*u)+.015*(1.-u);
    x=rad*cos(a)+.242*u*sin(6.*u-3.2*swimClock+ph);
    y=rad*sin(a)-.12*u+.18*u*sin(4.7*u+ph);
 }
 if(part==12||part==13){ // unfurled horn fins channel plankton
    z=.744+.795*u-.095*u*u;
    float s=v*2.-1.;
    float flare=(.141*sin(PI*u)+.152)*sqrt(max(.0001,1.-pow(u,4.)));
    float angle=1.04*s+.89*u-.36;
    x=side*(.427+.114*sin(3.8*u)-.164*u*u+flare*sin(angle)*(.97-.34*u));
    y=-.061+.043*u-.176*u*u+.26*(cos(angle)-.75)*sqrt(max(.0,1.-u*u))+.116*sin(1.84*u)*sin(ph+u);
    z-=.086*pow(abs(s),2.)*u;
 }
 if(part==14||part==15){
    float h=PI*u;
    x=side*(.479+.08*cos(h));
    y=.012+.085*sin(h)*sin(a);
    z=.827+.126*sin(h)*cos(a);
 }
 if(part==16){
    x=.448*s;
    y=-.008-.138*(1.-s*s)*cos(a);
    z=.95+.096*(1.-s*s)+.029*sin(a);
 }
 if(part==17){
    x=.452*s;
    y=-.088-.089*(1.-s*s)+.055*sin(a);
    z=.969+.055*cos(a);
 }
 if(part==18||part==19){
    x=side*(.20+.24*v*sin(PI*u));
    y=-.046-.074*v;
    z=-.87-.55*u;
 }
 obj=vec3(x,y,z);
 float tip=clamp((abs(x)-.26)/2.6,.0,1.);
 float stroke=ph-1.11*tip+.49*z;
 // Flex travels towards the wing tips and into the trailing edge.
 float release=sin(1.21*ph-3.71*tip+.94*z);
 float fold=tip*tip*(.044+.053*smoothstep(.24,.92,tip));
 y+=release*fold+.024*sin(8.35*z+5.14*tip-1.21*ph)*tip;
 y+=.0061*sin(19.73*z-2.12*ph-.76*x)*tip*tip;
 float beta=1.02*sin(stroke)-.033;
 y+=1.24*pow(tip,1.63)*beta+(z*.051-.094)*(.4+.6*tip);
 x*=1.-.158*pow(tip,1.48)*beta*beta;
 y+=.043*sin(2.*ph+1.7*z)*(.4+.61*tip);
 y+=.28*pow(tip,1.5)*sin(4.58*tip+.78*ph+.08*z)+.036*x*x;
 z+=.23*tip*tip*cos(stroke);
 vec3 V=vec3(x,y,z);
 V.xy=rot(.112*sin(1.15*swimClock+.31)+.096)*V.xy;
 V.yz=rot(.097*sin(ph-.12)-.037)*V.yz;
 return V;
}
void main(){
  float u=grid.x,v=grid.y;
  kind=int(grid.z+.1);
  smoothN=vec3(0.);
  st=grid.xy;
  if(kind<10){
    Agent f=fish[gl_InstanceID];
    seed=f.vel.w;
    vec3 z=normalize(f.vel.xyz);
    vec3 x=normalize(cross(vec3(.0001,1.,.0),z));
    vec3 y=cross(z,x);
    axisW=z;
    float glint=.59*sin(2.43*swimClock+1.4*f.pos.x+1.7*f.pos.y+.61*f.pos.z)+.16*sin(12.*seed+3.48*swimClock);
    vec3 G=minnow(u,v,kind,seed,length(f.vel.xyz));
    G.xy=rot(glint)*G.xy;
    world=f.pos.xyz+mat3(x,y,z)*G*f.pos.w;
    tint=y;
  }else{
    int who=gl_InstanceID;
    seed=float(who)*.47+.013;
    float stroke=swimClock*(1.95+.21*seed)+2.67+float(who)*4.7;
    vec3 q=manta(u,v,kind,who,stroke);
    vec3 savedObj=obj;
    vec3 dp=manta(clamp(u+.00043,0.,1.),v,kind,who,stroke)-manta(clamp(u-.00043,0.,1.),v,kind,who,stroke);
    vec3 dq=manta(u,clamp(v+.001,0.,1.),kind,who,stroke)-manta(u,clamp(v-.001,0.,1.),kind,who,stroke);
    obj=savedObj;
    float bearing=.614+.08*sin(1.04*swimClock+.17);
    vec3 main=rayCentre;float size=1.;
    if(who==1){main=vec3(2.71-.83*swimClock,-2.76+.15*swimClock,-14.29+.71*swimClock);bearing=-.85;size=.71;}
    if(who==2){main=vec3(-5.67+.54*swimClock,-2.68-.06*swimClock,-10.65+1.27*swimClock);bearing=.31;size=.57;}
    vec3 z=vec3(sin(bearing),0.,cos(bearing));
    vec3 x=normalize(cross(vec3(0.,1.,0.),z));
    axisW=z;
    world=main+size*mat3(x,vec3(0,1,0),z)*q;
    vec3 outN=cross(dp,dq);
    smoothN=mat3(x,vec3(0,1,0),z)*(outN/max(length(outN),1.e-10));
    tint=vec3(0,1,0);
  }
#ifdef SUN_PROJECTOR
  // Project the same animated anatomy towards the surface along the
  // transmitted sun. Vertical depth is monotonic along that direction.
  vec2 sunUV=(world.xz-world.y*vec2(-.278,-.685)/.67-vec2(.23,-8.95))/22.;
  gl_Position=vec4(2.*sunUV,2.*(1.-world.y)/12.-1.,1.);
#else
  vec3 view=transpose(seaBasis)*(world-seaOrigin);
  float z=view.z;
  vec2 plane=2.*view.xy*vec2(R.y/R.x,-1.)*seaLens-2.*jitter*z/R;
  gl_Position=vec4(plane,z*1.002-.060,z);
#endif
}
