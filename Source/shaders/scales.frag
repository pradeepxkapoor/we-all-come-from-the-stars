#version 430
uniform vec3 seaOrigin;
uniform float swimClock;
uniform sampler3D noiseTex;
#include "rays"
in vec3 world,obj;
in vec3 smoothN;
in vec3 axisW,tint;
in vec2 st;
flat in int kind;
flat in float seed;
out vec4 sampleOut;
float sq(float x){return x*x;}
float bell(float x){return exp(-x*x);}
float f(vec3 x){return textureLod(noiseTex,(x+.5)/128.,0.).x-.5;}
vec3 warp(vec3 x){return textureLod(noiseTex,(x+.5)/128.,0.).xyz-.5;}
float groove(vec3 p){return f(p)+.61*f(p.zxy*2.1)+.36*f(p.yzx*4.37)+.16*f(p*9.1);}
float hash21(vec2 p){vec3 q=fract(p.xyx*vec3(.1031,.1030,.0973));q+=dot(q,q.yzx+33.3);return fract((q.x+q.y)*q.z);}
void main(){
 vec3 n=normalize(cross(dFdx(world),dFdy(world)));
 if(dot(smoothN,smoothN)>.41)n=normalize(smoothN);
 vec3 ray=world-seaOrigin;
 float z=length(ray);
 if(dot(n,ray)>0.)n=-n;
 vec3 d=ray/z;
 vec3 K=normalize(vec3(-.278,.67,-.685));
 vec3 R=reflect(d,n);
 float a=clamp(dot(-d,n),.0,1.);
 float facing=dot(n,K);
 float sun=pow(max(.0,dot(K,R)),17.);
 float glint=pow(max(.0,dot(K,R)),121.);
 float ice=pow(1.-a,3.32);
 float shade=solarVisibility(world,.021);
 float flux=waveLight(world)*(.16+.84*shade);
 float caustic=.08+.94*smoothstep(.65,2.65,flux);
 float sunPath=clamp(.175+flux*.825,.16,3.41);
 float light=clamp(.27+.75*facing*(.55+.45*shade),.0,1.);
 vec3 outL;
 if(kind<10){
    float side=dot(n,tint);
    float dark=smoothstep(-.05,.084,obj.y);
    float line=bell((obj.y-.013-.018*obj.z)/.006);
    float dots=smoothstep(.51,1.,cos(146.*obj.z))*bell((obj.y-.043)/.011);
    vec3 foil=mix(vec3(.322,.514,.558),vec3(.029,.134,.17),dark);
    foil*=1.-.68*dots;
    float twinkle=.74+.62*bell((dot(R,vec3(.0,1.,.0))-.81)/.085);
    float ambient=clamp(.31+.41*side,.06,1.);
    float shadow=bell((world.x+.1-.83*(swimClock-2.3))*.65)*bell((world.z+6.53-1.4*(swimClock-2.3))*.68);
    vec2 unitEye=vec2((obj.z-.38),obj.y-.018);
    float eye=length(unitEye);
    float scale=sin(obj.z*386.+sin(156.*obj.y))*sin(161.*obj.y);
    float arc=bell((obj.z-.289-2.41*sq(obj.y))/.008);
    float albedo=.24*ambient+.54*light+.23*caustic+.048*scale*ambient;
    outL=foil*albedo*twinkle+vec3(.12,.29,.33)*line*ambient;
    outL+=vec3(.75,.953,.96)*(.91*sun+1.44*glint+.064*ice);
    outL+=vec3(.71,1.,.99)*pow(max(.0,dot(R,normalize(vec3(.25,.71,.46)))),48.)*.39;
    outL+=vec3(.57,.63,.49)*(.24*arc+.82*bell((eye-.021)/.007))*ambient;
    outL*=mix(.024,1.,smoothstep(.013,.019,eye))*(1.-.64*shadow);
    outL+=vec3(.17,.39,.44)*bell(length(unitEye-vec2(.004,.006))/.005);
    if(kind!=0)outL*=.26+.24*sq(sin(st.x*49.21+st.y*4.12));
    float scute=pow(.5+.5*cos(329.*obj.z+1.91*sin(159.*obj.y)),4.);
    vec3 enamel=mix(vec3(.83,1.07,1.14),vec3(1.28,1.11,.72),.48+.45*sin(seed*77.5+9.6*side));
    outL*=mix(vec3(1.),enamel,.19+.32*scute);
    outL*=(.64+.48*seed)*(.42+.57*sunPath);
 }else{
    float top=1.-smoothstep(.35,.58,st.y);
    if(kind!=10)top=smoothstep(-.054,.049,obj.y);
    vec2 p=vec2(abs(obj.x),obj.z);
    vec3 skin=vec3(.009,.021,.026);
    vec3 ventral=vec3(.53,.625,.59);
    float noise=groove(obj*5.43+.274*warp(obj*19.6));
    float detail=groove(obj*92.5);
    float shape=1.-smoothstep(.89,2.21,p.x+.026*noise+.017*detail+.34*smoothstep(.04,.84,-p.y));
    shape*=1.-smoothstep(.34,1.05,p.y-.28*p.x+.117*noise);
    shape*=smoothstep(-1.29,-.48,p.y+.42*p.x+.108*noise);
    shape+=.38*bell((p.x-.38+.28*p.y)*9.)*smoothstep(.25,.57,p.y);
    float vent=0.;
    for(int j=0;j<5;j++){
        float i=float(j);
        float v=p.y- .571+.147*i+.73*sq(p.x-.23)+.025*noise+.043*i*(p.x-.22);
        float mask=smoothstep(.09,.244,p.x)*(1.-smoothstep(.427-.006*i,.608-.019*i,p.x));
        vent+=mask*(bell(v/.021)-.83*bell((v+.030)/.020));
    }
    float spots=0.;
    for(int i=0;i<3;i++){
       vec2 space=obj.xz*(4.08+float(i)*5.33)+seed*57.;
       vec2 cell=floor(space);
       vec2 local=fract(space)-.5;
       float r=hash21(cell+4.7);
       float rr=length(local+vec2(hash21(cell),hash21(cell+43.))*.53-.265);
       spots+=smoothstep(.71,.93,r)*(1.-smoothstep(.114,.23,rr+.065*noise));
    }
    spots*=smoothstep(.11,.48,noise+.27-.31*obj.z);
    float topMarks=bell((p.y-.53+.68*p.x)*4.)*smoothstep(.13,.48,p.x)*(1.-smoothstep(1.24,1.9,p.x));
    vec3 belly=mix(vec3(.029,.062,.071),ventral,clamp(shape+.036*noise,.0,1.))*(1.-.946*clamp(spots,.0,1.));
    belly*=clamp(1.-vent*.99,.036,1.38);
    if(kind==10)skin=mix(belly,skin+vec3(.07,.11,.10)*topMarks,top);
    if(kind==11||kind==18||kind==19)skin*=.87;
    if(kind==12||kind==13)skin=mix(vec3(.018,.042,.051),ventral,.65*(1.-top));
    if(kind==14||kind==15)skin=mix(vec3(.033,.099,.101),vec3(.002,.003,.004),bell((obj.z-.866)*21.));
    if(kind==16)skin=vec3(.002,.005,.006);
    if(kind==17)skin=vec3(.125,.222,.216);
    float graze=pow(clamp(dot(-d,K),.0,1.),4.);
    float rim=clamp(ice+pow(1.-a,1.7)*.074,.0,1.);
    float water=.097+.10*max(.0,n.y)+.61*light+.14*caustic*light;
    water+=.046*pow(max(0.,dot(-d,n)),.88)+.014*(.5+.45*noise);
    water+=.044*(.68+.31*noise)*caustic*max(.18,.6+n.y);
    outL=skin*vec3(.527,.916,1.05)*water*(.94+.09*noise+.072*detail);
    outL+=vec3(.027,.063,.063)*rim*(.7+.73*caustic+.54*graze);
    outL+=vec3(.027,.063,.091)*sun+.012*glint;
    float glands=groove(obj*349.+.481*warp(obj*62.));
    float denticles=bell((detail+.39*glands)*13.);
    float edge=pow(smoothstep(.29,.98,p.x/2.78),1.25);
    float thickness=exp(-3.8*abs(obj.y))*(.31+.81*edge);
    float blood=bell((p.y+.24*p.x-.094+.33*noise)*5.);
    vec3 through=vec3(.061,.091,.061)*(.47+.43*blood)*thickness*max(0.,-facing);
    float ventGap=clamp(vent,.0,1.);
    outL*=.79+.34*noise+.16*detail+.15*glands+.18*denticles;
    // Rayleigh-coloured downwelling light wraps the underside and
    // resolves the gill apertures when the white belly crosses the sun.
    float bounce=smoothstep(-.3,.73,-n.y);
    vec3 transmitted=vec3(.36,.60,.71)*skin*(.123+.29*edge)*bounce*(.61+.48*caustic);
    outL=outL*(.97+.51*sunPath)+transmitted*(.51+.49*sunPath);
    outL+=vec3(.041,.047,.057)*rim*rim*min(1.8,sunPath)*(.39+.56*abs(detail));
    outL+=through*(.29+sunPath)*(.74+.43*noise)*(1.-ventGap);
    outL+=vec3(.017,.051,.069)*rim*sunPath*(.41+.72*denticles);
    if(kind==14||kind==15)outL+=vec3(.25,.39,.419)*pow(max(.0,dot(K,R)),33.);
    if(kind==10)outL+=vec3(.023,.013,.009)*clamp(-vent,0.,1.)*sunPath;
 }
 sampleOut=vec4(max(outL,vec3(.0)),z);
}
