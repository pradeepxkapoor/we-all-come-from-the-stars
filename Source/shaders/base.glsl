#version 430
out vec4 frag;
uniform float t,quality,randT,weight,filmTime,progression;
uniform int chapter,joinIndex;
uniform vec2 R,jitter,lensJ;
uniform sampler3D fieldA,fieldB,noiseTex;
uniform sampler2D skyTex,plate,plateB,plateC,plateD,plateE,plateF;
uniform float blendField,beatPhase;
#define PI 3.141592653589793
#define TAU 6.283185307179586
#define sat(x) clamp(x,0.,1.)
#define sq(x) ((x)*(x))
#define EPS 0.000001
float luma(vec3 a){return dot(a,vec3(.2126,.7152,.0722));}
float ramp(float a,float b,float x){float v=clamp((x-a)/(b-a),0.,1.);return v*v*(3.-2.*v);}
float ease(float x){x=sat(x);return x*x*x*(x*(x*6.-15.)+10.);}
float E(float a,float b,float x){return ease((x-a)/(b-a));}
float gauss(float x){return exp(-x*x);}
float hash12(vec2 p){
 vec3 v=fract(p.xyx*vec3(.1031,.1030,.0973));
 v+=dot(v,v.yzx+33.33);return fract((v.x+v.y)*v.z);
}
vec3 hash33(vec3 p){
 vec3 v=fract(p*vec3(.1031,.1030,.0973));
 v+=dot(v,v.yxz+33.33);return fract((v.xxy+v.yxx)*v.zyx);
}
float rng(){return fract(52.982145*fract(dot(floor(gl_FragCoord.xy),vec2(.06711056,.00583715)))+randT);}
vec2 disk(float r,float s){return sqrt(r)*vec2(cos(TAU*s),sin(TAU*s));}
vec2 aperture(){return disk(fract(lensJ.x+hash12(gl_FragCoord.yx+113.31)),fract(hash12(gl_FragCoord.xy)+lensJ.y));}
mat2 rot(float a){return mat2(cos(a),sin(a),-sin(a),cos(a));}
vec3 spin(vec3 p,float a,vec3 ax){
 return p*cos(a)+cross(ax,p)*sin(a)+ax*dot(ax,p)*(1.-cos(a));
}
mat3 aim(vec3 eye,vec3 target){
 vec3 f=normalize(target-eye);vec3 x=normalize(cross(f,vec3(0,1,0)));
 return mat3(x,cross(x,f),f);
}
vec3 filmray(vec2 p,vec3 cam,vec3 target,float focal){
 return aim(cam,target)*normalize(vec3(p,focal));
}
vec2 sphere(vec3 ro,vec3 rd,float r){
 float b=dot(ro,rd),d=b*b-dot(ro,ro)+r*r;
 return d>0.?-b+vec2(-1.,1.)*sqrt(d):vec2(1e4,-1e4);
}
vec2 latlong(vec3 d){d=normalize(d);return vec2(.5+atan(d.z,d.x)/TAU,.5-asin(clamp(d.y,-1.,1.))/PI);}
vec3 sky(vec3 d,float m){
 vec2 uv=latlong(d);vec3 s=textureLod(skyTex,uv,max(m,0.)).rgb;
 return s*s;
}
float n(vec3 p){return textureLod(noiseTex,(p+.5)/128.,0.).x;}
vec3 n3(vec3 p){return textureLod(noiseTex,(p+.5)/128.,0.).xyz;}
const mat3 spinM=mat3(.00,.80,.60,-.80,.36,-.48,-.60,-.48,.64);
float fn(vec3 p,int count,float gain){
 float f=0.;float a=1.;
 for(int i=0;i<count;i++){
   f+=a*(n(p)-.5);
   p=spinM*p*2.051+vec3(17.7,-5.3,31.1);
   a*=gain;
 }
 return f;
}
float f3(vec3 p){return fn(p,3,.53);}
float f5(vec3 p){return fn(p,5,.55);}
vec3 flow(vec3 p){
 return n3(p)-.5+.52*(n3(spinM*p*2.03)-.5)+.28*(n3(p*4.23)-.5);
}
vec3 triplanar(sampler2D tex,vec3 p,vec3 nor,float lod){
 vec3 w=pow(abs(nor),vec3(4.));w/=max(.0001,w.x+w.y+w.z);
 return textureLod(tex,p.yz,lod).rgb*w.x+textureLod(tex,p.zx,lod).rgb*w.y+textureLod(tex,p.xy,lod).rgb*w.z;
}
vec3 kelvin(float h){
 float r=sat(1.74*h),g=sat(1.88*h-.29),b=sat(1.96*h-.83);
 return vec3(r*r,g*g*g,b*b*b)+vec3(.065,.24,.53)*max(0.,h-.90);
}
vec3 psf(vec2 p,float scale){
 float d=length(p)/scale;
 return vec3(1.,.97,.92)*(.016/(.0005+d*d)+1.8*exp(-d*4.5)+.040*exp(-d*.9));
}
vec3 safeLight(vec3 rgb){return clamp(rgb,vec3(0),vec3(35));}
vec3 transmittance(vec3 c,float d){return exp(-c*d);}
