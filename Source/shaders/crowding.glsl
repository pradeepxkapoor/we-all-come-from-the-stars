// Changing resolution through the erythrocyte interior. Neighbours use
// the same tetramer density volume, cropped on the near side of the ray.
// Distances in the hemoglobin pass are angstroms.
vec3 hemoglobinCloud(vec3 bg,vec3 o,vec3 d,mat3 M,float radius){
   float appear=E(61.45,62.04,t);
   if(appear<.001)return bg;
   vec3 x=transpose(M)*(o-centreHb);
   vec3 v=transpose(M)*d;
   // The detailed focal molecule remains visible through the changing
   // section. Neighbours fill the volume behind and beside it.
   float delta=max(.0,radius-277.);
   float front=min(.0,radius-94.);
   float h=max(.005,radius-152.)+1.55*rng();
   float ds=1.22/max(.56,quality);
   vec3 c=vec3(0.);
   float tr=1.;
   float eyeRange=radius*.125;
   float last=radius+226.;
   for(int i=0;i<530&&h<last;i++){
     vec3 p=x+v*h;
     vec3 g=p/68.+.137*flow(p*.013);
     vec3 cell=floor(g+.5);
     vec3 key=hash33(cell+71.46);
     vec3 localPt=(g-cell)*68.;
     vec3 off=(key-.5)*14.+3.25*sin(t*3.44+17.*key);
     vec3 u=localPt-off;
     float dist=length(u);
     if(dot(cell,cell)<.01||cell.z<-.51){
         h+=max(ds,min(8.1,31.1-abs(localPt.z)));continue;
     }
     if(dist>36.1){h+=max(ds,min(5.,.72*(dist-36.)));continue;}
     u.xy=rot(TAU*key.x+t*.37)*u.xy;
     u.xz=rot(TAU*key.z-.43*t)*u.xz;
     u.yz=rot(TAU*key.y+.21*t)*u.yz;
     vec4 raw=subunits(u+centreHb);
     float m=dot(raw,vec4(1.));
     if(m<.094){h+=ds*1.24;continue;}
     vec2 e=vec2(.52,.0);
     vec3 p0=u+centreHb;
     vec3 N=-vec3(envelope(p0+e.xyy)-envelope(p0-e.xyy),envelope(p0+e.yxy)-envelope(p0-e.yxy),envelope(p0+e.yyx)-envelope(p0-e.yyx));
     N=normalize(N+vec3(.00001));
     float l=dot(N,normalize(vec3(-.34,.77,-.62)));
     float rim=pow(1.-abs(dot(N,v)),3.);
     float bright=.26+.81*sq(sat(.46+.61*l));
     float pigment=sat((raw.x+raw.w)/max(.01,m));
     vec3 col=mix(vec3(.24,.043,.052),vec3(.41,.052,.025),pigment);
     col*=.72+.47*f3(u*3.41)+.22*key.y;
     col+=vec3(.41,.23,.14)*(.52*rim+.15*sq(sat(l)));
     float fog=exp(-.0053*max(.0,h-radius+27.));
     return mix(bg,col*bright*(.41+.59*fog),appear*.78*fog);
   }
   return bg;
}
