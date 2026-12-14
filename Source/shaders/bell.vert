#version 430
// The displaced bell sends a contraction wave from its margin toward the
// inner oral arms. Each pigment channel is tied to material coordinates.
in vec3 grid;
uniform vec2 R,jitter,pupil;
uniform vec3 seaOrigin;
uniform mat3 seaBasis;
uniform float seaLens,swimClock,hairs;
uniform int level;
out vec3 posWorld,localPos;
out vec2 uv;
flat out int part;
flat out vec3 gene;
flat out float life;
const float PI=3.14159265,TAU=6.28318531;
mat2 rot(float a){return mat2(cos(a),sin(a),-sin(a),cos(a));}
vec3 hash33(vec3 p){
 vec3 v=fract(p*vec3(.1031,.1030,.0973));
 v+=dot(v,v.yxz+33.33);return fract((v.xxy+v.yxx)*v.zyx);
}
float bell(float x){return exp(-x*x);}
float pulse(float a){return pow(.5+.5*cos(a+.41*sin(a)),1.5);}
float angle,theta,turn,diam,high;
vec3 dome(float t,float s,int inner){
 float phase=pulse(theta+.96*s+.159*sin(3.*t+.17*theta));
 float r=sin(s*1.624)*(1.-.224*phase*pow(s,2.3));
 float lobes=.029*cos(8.*t+.47*sin(4.*t))+.009*sin(16.*t+turn)+.015*sin(3.*t+2.4*turn)+.012*sin(7.*t+turn*.62);
 float wave=.014*cos(4.*t+5.*s+turn)+.014*sin(13.*t+2.*s)+.015*sin(3.*t+5.*s+1.8*turn);
 r*=1.+lobes*pow(s,3.);
 float y=high*cos(1.624*s)-.155*phase*s*s;
 y+=.041*cos(8.*t+.32*sin(4.*t)+.21)*pow(s,3.);
 y+=.042*cos(4.*t+turn)*s*s+.019*sin(3.*t+turn)*s*s;
 y+=wave*s;
 r+=.0045*sin(32.*t+.7*sin(12.*t)+1.4*turn)*s*s;
 if(inner==1){
   y-=.086*(1.-s*s)+.024;
   r*=.928+.047*(1.-s);
   y+=.028*sin(4.*t+.27)*bell((s-.35)/.21);
 }
 return vec3(cos(t)*r,y,sin(t)*r);
}
void main(){
 int j=gl_InstanceID;
 part=int(grid.z+.2);
 float u=grid.x,v=grid.y;
 vec3 a=hash33(vec3(j,11.78,float(level)+.613));
 vec3 b=hash33(vec3(j,317.481,float(level)+.34));
 vec3 c=hash33(vec3(j,.537,8.124));
 float t=swimClock;
 float k=t-6.75;
 bool lead=level==2;
 gene=lead?vec3(.97,.45,.92):a;
 theta=3.4*t+31.3*b.y+1.09*t*c.z;
 if(lead)theta=3.33*(t-6.22);
 float compress=pulse(theta);
 float lift=compress-.34;
 turn=theta*.36;
 vec3 ctr;
 float radius;
 if(lead){
    float late=smoothstep(6.67,7.82,t);
    ctr=vec3(.973-.136*k-.014*late,-5.334+.211*k-.085*late,-10.154+.042*k);
    ctr+=vec3(.018*cos(2.3*k),.027*sin(theta-.4),-.016*sin(theta));
    radius=.347;
 }else if(level==1){
    vec3 group[14]=vec3[14](
       vec3(-.52,-4.76,-8.89),vec3(2.27,-5.17,-8.44),vec3(-.11,-5.79,-10.10),
       vec3(2.36,-4.58,-10.9),vec3(2.78,-6.19,-10.22),vec3(-1.29,-5.19,-10.86),
       vec3(-.43,-3.26,-10.63),vec3(1.28,-4.44,-9.29),vec3(.72,-6.36,-9.56),
       vec3(-.03,-5.09,-11.47),vec3(1.38,-5.83,-11.72),vec3(1.97,-4.75,-12.31),
       vec3(2.17,-5.23,-10.66),vec3(1.97,-5.86,-9.35));
    ctr=group[j];
    radius=.125+.192*b.y;
    if(j==0||j==1)radius=.389;
    ctr+=vec3(.072*cos(theta*.26+51.*a.x),(.21+.14*a.z)*k+.045*sin(theta),.041*k*sin(a.y*11.5));
 }else{
    ctr=vec3(.51+(a.x-.5)*12.89,-4.81+6.63*(a.y-.5),-10.27-6.15*a.z);
    ctr.y+=k*(.15+.15*c.x)+.03*sin(theta);
    ctr.x+=.154*sin(turn*.48+79.81*b.x);
    radius=.065+.204*b.y;
 }
 high=.438+.165*compress+.136*b.y;
 if(lead)high=.437+.117*compress;
 angle=TAU*u;
 vec3 q=vec3(.0);uv=grid.xy;
 if(part<=1){
    q=dome(angle,v,part);
 }else if(part==2){
    q=dome(angle,1.,0);
    vec3 q2=dome(angle,1.,1);
    q=mix(q,q2,v);
    q.y-=.023*sin(PI*v)*(.59+.36*sin(72.*angle+1.56*sin(21.*angle)));
 }else if(part<=6){
    // Four folded oral ribbons, their edges travelling at different phases.
    float base=PI*.5*float(part-3)+.30;
    float spin=base+1.48*u+.36*sin(theta*.67+u*4.2);
    float phi=(v-.5)*2.;
    float length=(1.70+.18*cos(base*3.+4.17*b.y))*(lead?1.47:1.);
    float swell=pow(max(.0,sin(PI*u)),.722);
    float curl=sin(17.*u+2.8*phi+theta*.61+base);
    float fold=.032*sin(46.*u+4.8*phi+1.13*turn)+.009*sin(92.*u-1.11*phi+base);
    float rad=.104+.341*swell+.09*u*sin(5.6*u+theta*.6+base*.38);
    rad+=.089*curl*swell+.11*phi*swell;
    float lift=.086*sin(13.*u+2.*phi+turn)*swell;
    float phase=.32*phi*(.65+.48*curl)+.055*phi*fold;
    q=vec3(cos(spin+phase)*rad,high-.107-u*length+lift+fold*phi,sin(spin+phase)*rad);
    q.xz+=.110*u*vec2(sin(6.5*u+.59*turn),cos(4.*u+.77*turn));
    q.y+=.041*sin(u*35.+base)*phi*phi*swell;
 }else if(part<=10){
    float side=PI*.5*float(part-7)+.3;
    float va=gene.z*17.+side;
    float b=TAU*(.102+.812*u)-PI+.092*sin(va*2.7+.21*theta);
    float swell=.81+.07*cos(b*4.8+va)+.056*sin(1.17*b+va+turn);
    float roughness=.041*sin(b*14.2+va)+.026*sin(21.*b+1.63*va)+.034*sin(34.*b+v+va);
    float width=.024*(.19+.98*pow(sin(PI*clamp(u,.00001,.99999)),.66))*(1.+roughness*1.9);
    vec2 w=vec2(.235+.012*cos(side+turn),.011*cos(3.*b+va))+(.163+.011*roughness+width*cos(TAU*v))*vec2(swell*cos(b),1.021*sin(b));
    w.x+=.018*cos(2.05*b+va+.59*turn)+.026*cos(2.*b+.16);
    w.y+=.011*sin(4.4*b+.29*turn+va);
    side+=.056*cos(gene.x*13.46+side*1.77);
    w=rot(side)*w;
    float s=asin(length(w))/1.624;
    q=vec3(w.x,high*cos(1.624*s)-.096+.018*sin(TAU*v)+.022*sin(3.*b+side)+.021*sin(5.1*b+.41*turn+va),w.y);
 }else{
    float id=float(part-20);
    vec3 r=hash33(vec3(id*1.81,1.47,gene.y));
    float ang=TAU*(id+.42*r.x)/hairs;
    q=dome(ang,1.,0);
    float length=.068+.292*r.y*r.y;
    if(r.z>.965)length+=.224*r.x;
    vec2 chute=vec2(cos(ang),sin(ang));
    q.y-=u*length*(.83+.19*sin(theta+id));
    q.xz+=chute*u*(.125+.083*r.x+.164*cos(theta+.56*u+r.y));
    q.xz+=chute*u*.018*sin(u*10.7+turn+r.z*4.);
    q.xz+=vec2(.053,.029)*u*cos(turn*1.32+ang);
    q.xz+=vec2(-chute.y,chute.x)*(v-.5)*.0067*(1.-.61*u);
 }
 localPos=q;
 q.xz=rot(.29*turn+2.*a.y)*q.xz;
 float tilt=lead?mix(.32,1.53,smoothstep(5.04,7.89,t))+.107*sin(.49*theta):.41+.69*(b.y-.39)+.36*sin(2.61*a.x+.38*turn);
 q.xy=rot(lead?.19-.34*smoothstep(5.2,7.8,t):1.26*(b.x-.42)+.18*cos(.76*turn))*q.xy;
 q.yz=rot(tilt)*q.yz;
 posWorld=ctr+q*radius;
 vec3 view=transpose(seaBasis)*(posWorld-seaOrigin);
 float z=view.z;
 float fd=max(.067,length(ctr-seaOrigin)*.8);
 vec3 heart=vec3(.945-.141*k,-5.344+.183*k,-10.154+.042*k);
 float focus=length(heart-seaOrigin)-.112;
 float macro=smoothstep(5.1,7.82,t);
 float blur=clamp(.0068*(1.-z/max(.091,focus))*macro,-.022,.022);
 vec2 stop=sqrt(pupil.x)*vec2(cos(TAU*pupil.y),sin(TAU*pupil.y));
 view.xy+=blur*stop;
 life=smoothstep(3.68,4.98,t)*(1.-smoothstep(7.51,8.13,t));
 vec2 plane=2.*view.xy*vec2(R.y/R.x,-1.)*seaLens-2.*jitter*z/R;
 gl_Position=vec4(plane,z*1.002-.034,z);
}
