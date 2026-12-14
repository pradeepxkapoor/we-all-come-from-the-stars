// A smaller scale comes into focus behind the bell. These centric
// diatoms have two silica valves and overlapping girdle bands. The
// translucent pore walls have a different highlight from the chloroplasts.
float frustule(vec3 q,float height){
 float r=length(q.xy);
 float radius=1.-.022*ramp(.045,-.05,q.z);
 vec2 d=vec2(r-radius,abs(q.z)-height-.101*max(.0,1.-r*r));
 return length(max(d+.082,0.))+min(max(d.x,d.y)+.082,0.)-.082;
}
float poreGarden(vec2 p,float num){
 float r=length(p);
 float phi=atan(p.y,p.x);
 float l=r*num;
 float band=floor(l);
 float N=max(6.,6.*floor(band+1.));
 float x=(phi/TAU+.5)*N;
 vec2 a=vec2(fract(x+.5+.5*mod(band,2.))-.5,fract(l)-.5);
 float hole=length(a*vec2(1.,1.02));
 float web=1.-ramp(.25,.44,hole);
 float rim=gauss((hole-.424)*22.);
 return (.84-.69*web+.74*rim)*ramp(.926,.816,r)*ramp(.076,.154,r);
}
vec3 plankton(vec3 base,vec3 cam,vec3 rd,float end){
  vec3 L=normalize(vec3(-.61,.72,.40));
  float time=filmTime-55.21;
  vec3 outC=base;
  for(int j=0;j<42;j++){
    vec3 a=hash33(vec3(725.24,15.,j));
    vec3 b=hash33(vec3(42.,91.7,j));
    vec3 c=(a-.5)*vec3(6.,3.5,3.62)+vec3(-.38,.02,-.88);
    c+=vec3(.12*time,.17*sin(.91*time+18.*a.x),.041*cos(.7*time+a.y));
    float sz=.02+.111*pow(b.z,3.);
    // A continuous skirting motion prevents a valve disappearing when
    // its trajectory would otherwise graze the membrane.
    float d0=length(c),safe=.88+sz;
    c*=1.+.5*(safe-d0+sqrt(sq(d0-safe)+.0064))/max(.001,d0);
    if(j==0){
      c=vec3(-.993-.061*time,.436-.081*time,1.086+.021*time);
      sz=.319;
    }
    if(j==1){
      c=vec3(.928+.046*time,-.447+.113*time,.53+.079*time);
      sz=.252;
    }
    if(j==2){
      c=vec3(-.438-.11*time,-.532+.037*time,.102+.081*time);
      sz=.123;
    }
    vec2 z=sphere(cam-c,rd,sz*1.121);
    if(z.x<.0||z.x>end)continue;
    vec3 n=normalize(b*2.-1.);
    if(j==0)n=normalize(vec3(.33,-.56,1.));
    if(j==1)n=normalize(vec3(-.52,.126,.26));
    vec3 axis=normalize(a-.5);
    n=spin(n,(time-.37)*(.383+.512*b.y),axis);
    vec3 u=normalize(cross(n,vec3(.63,-.31,.293)));
    vec3 v=cross(n,u);
    mat3 M=mat3(u,v,n);
    vec3 dir=transpose(M)*rd;
    vec3 lo=transpose(M)*(cam-c)/sz;
    float s=z.x/sz;
    float h=.128+.15*b.y;
    for(int k=0;k<25;k++){
       vec3 q=lo+dir*s;
       float stepD=frustule(q,h);
       if(stepD<.0004){
          end=s*sz;
          vec2 e=vec2(.002,0);
          vec3 localN=normalize(vec3(frustule(q+e.xyy,h)-stepD,frustule(q+e.yxy,h)-stepD,frustule(q+e.yyx,h)-stepD));
          vec3 wn=normalize(M*localN);
          vec3 warped=q+.0097*flow(q*13.+7.*a);
          float r=length(warped.xy);
          float phi=atan(warped.y,warped.x);
          float side=ramp(.945,.984,r);
          float grain=fn(warped*41.,4,.54);
          float lid=ramp(.197,.799,abs(localN.z));
          float pores=poreGarden(warped.xy,17.+floor(6.*b.x));
          float rad=cos((phi+.036*r)*96.)+grain*.32;
          float rills=gauss(sin((q.z+.0034*grain)*82.)*5.);
          float ring=gauss((r-.934+.003*grain)*154.);
          float collar=gauss(abs(q.z+.011+.005*grain)*123.);
          float rim=gauss((r-.865)*72.)+.5*gauss((r-.896)*125.);
          float pin=gauss((r-.898)*89.)*gauss((rad-.70)*6.);
          float cortex=pores*lid+.97*ring+.38*rim+1.61*pin;
          cortex+=side*(.6+.49*rills+.79*collar+.31*rad);
          float radial=.61+.11*sin(21.*phi+1.09*r);
          float stains=gauss((r-radial)/.288)*ramp(-.05,.53,f5(q*5.2+flow(q*4.2)));
          vec3 frond=vec3(q.xy*vec2(9.,11.),1.121*a.x);
          frond+=1.71*flow(frond*.36+vec3(.0,.0,b.y));
          vec3 small=hash33(floor(frond)+.71);
          vec2 center=rot(small.z*25.)*(fract(frond.xy)-.5-.18*(small.xy-.5));
          float bodies=ramp(.437,.163,length(center*vec2(.91,1.91)))*(.42+.79*small.y);
          bodies*=ramp(.0,.19,r)*ramp(.91,.69,r);
          float pigment=gauss((r-.733+.099*grain)/.25);
          float glint=pow(sat(dot(L,reflect(rd,wn))),31.);
          float f=pow(1.-abs(dot(wn,rd)),2.);
          float toward=.114+.70*sat(.28+.72*dot(wn,L));
          float textureLight=exp(.42*grain)*(.46+1.31*toward);
          vec3 sheen=vec3(.148,.38,.39)*(.72+1.44*f)*cortex;
          sheen+=vec3(.457,.635,.58)*(glint*(.44+.46*pores)+.73*ring+.41*rim+.47*collar*side);
          vec3 contents=mix(vec3(.20,.109,.044),vec3(.58,.343,.071),b.y);
          vec3 bodyL=base*vec3(.53,.84,.91)*(.63+.31*pores);
          bodyL+=contents*(.62*stains+.71*bodies*pigment)*lid;
          bodyL+=sheen*.64;
          float light=exp(-.52*end)*(.87+.32*b.x);
          outC=mix(base,bodyL*textureLight,light);
          break;
       }
       s+=stepD*.90;
       if(s*sz>min(z.y,end))break;
    }
  }
  return outC;
}
