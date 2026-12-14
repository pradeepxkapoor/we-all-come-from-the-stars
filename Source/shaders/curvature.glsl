// A finite-distance camera observes a Schwarzschild lens.
// In units of the Schwarzschild radius, u = 1/r. Integrate the null
// orbit in its own plane. Orbit intersections also reveal the back of
// the disc. Its moving gas and emissivity are a visual interpretation.
vec2 tangentGR(vec2 y){return vec2(y.y,1.5*y.x*y.x-y.x);}
vec2 orbitStep(vec2 y,float h){
 vec2 s=tangentGR(y);
 vec2 m=tangentGR(y+.5*h*s);
 vec2 k=tangentGR(y+.5*h*m);
 vec2 f=tangentGR(y+h*k);
 return y+(h/6.)*(s+2.*m+2.*k+f);
}
float plasmaThread(vec3 p){
  float a=f3(p*1.31+1.04*flow(p*.59));
  float s=gauss((a-.049)*15.);
  return s*.46+.54*exp(2.76*a);
}
vec4 plasmaCrossing(float r,vec3 contact,vec3 K,vec3 ortho,vec3 e,vec3 direction,float time,float turns){
 if(r<2.87||r>16.)return vec4(.0);
 vec2 dir=vec2(dot(contact,ortho),dot(contact,e));
 float orbit=1./sqrt(2.*r*r*r);
 float theta=-time*orbit;
 vec2 uv=rot(theta)*dir;
 vec2 skew=rot(4.47*log(r)-1.42*theta)*dir;
 vec3 coord=vec3(uv*(2.4+.69*r),r*4.85);
 vec3 S=vec3(skew*1.36,log(r)*14.1);
 float rr=r+.053*f3(S*1.73);
 float torus=ramp(2.94,3.87,rr)*ramp(15.92,8.36,rr);
 float arm=.41+.59*sq(.5+.5*skew.x*skew.y*2.);
 vec3 w=flow(coord*.84);
 float turbulence=f5(.73*coord+.93*w);
 float lanes=f3(vec3(uv*1.8,rr*5.3+turbulence*1.47));
 float strand=fn(2.8*coord+3.22*w+2.1*turbulence,5,.61);
 float hot=gauss((strand+.11*lanes)*12.1);
 float line=gauss((lanes-.13+.14*strand)*7.5);
 float filigree=gauss((fn(coord*15.+7.*w,4,.64)-.23*lanes)*17.);
 float pulse=plasmaThread(coord*1.66+.59*w+strand);
 float temp=exp(clamp(1.9*turbulence+1.41*lanes+.91*strand,-2.,2.1));
 float speed=sqrt(.5/(r-1.));
 vec3 vel=normalize(cross(K,contact))*speed;
 float doppler=sqrt(max(.0,1.-speed*speed))/(1.+dot(vel,direction));
 float shift=sqrt(1.-1./r)*doppler;
 float effective=pow(3.9/r,.81)*shift*(.87+.09*temp);
 float radiance=pow(shift,3.14)*pow(4.1/r,2.42);
 vec3 gold=mix(vec3(.72,.15,.053),vec3(1.21,.69,.32),ramp(.32,.74,effective));
 gold=mix(gold,vec3(.78,.94,1.31),ramp(.71,1.22,effective));
 vec3 electric=mix(vec3(.43,.113,.067),vec3(.093,.363,.86),ramp(.22,.87,shift));
 float spiral=(.32+.52*line+.16*hot+.20*filigree+.113*pulse)*(temp+.16);
 float density=torus*(.44+.45*arm)*(.33+spiral*.82);
 float cosK=abs(dot(K,direction));
 float opacity=1.-exp(-density*.77/(.12+cosK));
 vec3 emit=gold*(1.19*arm+.52*spiral)+electric*(.038+.61*filigree*hot+.17*hot);
 // Alternating optically thick and thin layers cross the same
 // gravitationally bent ray. The colour shifts with the orbiting gas.
 vec3 strandUV=vec3(uv*6.61,log(r)*79.+turbulence*2.34+1.28*strand);
 float frozenLane=f3(strandUV+1.42*flow(strandUV*.48));
 float arc=gauss((frozenLane+.29*strand+.18*lanes-.16)*19.);
 float rupture=gauss((frozenLane+.101+.49*turbulence)*9.);
 float dustCover=exp(-.6*rupture*(.21+torus)/(cosK+.3));
 emit*=exp(.94*frozenLane)*(.57+.5*dustCover);
 emit+=gold*arc*torus*(.63+.63*temp)+electric*filigree*hot;
 opacity=1.-pow(max(0.,1.-opacity),.93+.27*rupture+.44*arc);
 vec3 lineLight=emit*radiance*(.75+.43*turns);
 return vec4(lineLight*opacity,opacity);
}
vec3 behindLens(vec2 film,vec3 direction,vec2 anchor,float focal){
 vec3 straight=normalize(vec3((film-anchor)*focal,-1.));
 float dotDir=dot(straight,direction);
 float ordinary=ramp(.12,.55,-direction.z);
 ordinary=mix(ordinary,1.,ramp(.83,.98,dotDir));
 vec3 beyond=sky(direction,.76)*vec3(1.74,1.85,2.82);
 vec3 shade=textureLod(plate,latlong(direction*vec3(-1.,1.,1.)),1.).rgb;
 beyond+=shade*shade*vec3(.28,.29,.56);
 if(ordinary<.0001)return beyond;
 vec2 co=anchor+direction.xy/(focal*max(.14,-direction.z));
 return mix(beyond,scene(co),ordinary);
}
vec3 deflect(vec2 film){
 float F=filmTime;
 if(F<29.65||F>33.93)return scene(film);
 float t0=F-31.634;
 float encounter=E(29.65,30.93,F)*(1.-E(32.52,33.93,F));
 // The camera first sees a dark knot against the shock. It follows a
 // curved path around it and exits through a different image of the sky.
 vec2 centre=vec2(-.099+.221*t0+.126*t0*t0*t0,.006+.133*t0+.029*cos(3.4*t0));
 float invR=encounter/(9.72+15.6*t0*t0);
 if(invR<.000002)return scene(film);
 float focal=1.19+.24*encounter;
 vec2 q=(film-centre)*focal;
 float h=max(.0000005,length(q));
 vec3 eye=vec3(0.,0.,1.);
 vec3 side=vec3(q/h,0.);
 float twist=.51-.21*t0-.22*sin(t0*1.61);
 float lat=.076+.376*E(32.39,30.20,F);
 vec3 J=vec3(-sin(twist)*cos(lat),cos(twist)*cos(lat),sin(lat));
 vec3 X=vec3(cos(twist),sin(twist),0.);
 vec3 Y=cross(J,X);
 vec2 y=vec2(invR,invR*sqrt(1.-invR)/h);
 float impact=1./sqrt(y.y*y.y+y.x*y.x*(1.-y.x));
 float hit=atan(-J.z,dot(side,J));
 if(hit<=.0)hit+=PI;
 float stepGR=quality>1.46?.033:quality>.97?.047:.077;
 float phi=0.,trans=1.;
 vec3 c=vec3(0.);
 float turns=0.;
 bool escaped=false;
 for(int i=0;i<485;i++){
    vec2 next=orbitStep(y,stepGR);
    if(phi+stepGR>=hit){
       vec2 state=orbitStep(y,hit-phi);
       if(state.x>.063&&state.x<.349){
         vec3 Q=eye*cos(hit)+side*sin(hit);
         vec3 tangent=-eye*sin(hit)+side*cos(hit);
         vec3 D=normalize(-state.y*Q+state.x*sqrt(1.-state.x)*tangent);
         vec4 crossing=plasmaCrossing(1./state.x,Q,J,X,Y,D,31.*t0+9.,turns);
         c+=trans*crossing.rgb;
         trans*=1.-crossing.a;
       }
       hit+=PI;
       turns+=1.;
    }
    if(next.x>.999||trans<.005)break;
    if(next.x<.0){
       phi+=stepGR*y.x/max(.000000001,y.x-next.x);
       escaped=true;break;
    }
    phi+=stepGR;y=next;
 }
 if(escaped&&trans>.006){
    vec3 dir=eye*cos(phi)+side*sin(phi);
    vec3 backdrop=behindLens(film,dir,centre,focal);
    c+=trans*backdrop;
 }
 // Fine unresolved images near the critical impact parameter, and a
 // faint scattering veil where the line of sight grazes the disk.
 float b=abs(impact-2.5980762);
 float fringe=.040/(.054+b*b*8.);
 vec3 chroma=mix(vec3(.38,.68,1.),vec3(1.,.49,.21),.44+.39*dot(X,side));
 c+=chroma*(.38*gauss(280.*b)+fringe*.092)*(.38+.55*trans);
 return c;
}
