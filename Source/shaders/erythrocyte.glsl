// A flexible network of junctions crossing the lens as the camera
// leaves the crowded globin interior. Local cross-section for clarity.
float membraneCoordinate(vec2 p,float u){
    vec3 field=vec3(rot(.38-.24*u)*p*3.14,u*.44);
    vec3 drift=flow(.77*field);
    float coarse=f3(field+.49*drift);
    float fine=f3(4.44*field+drift);
    float r=length((p+vec2(.065,-.04))*vec2(.83,1.23));
    return u-.696+.496*r-.073*coarse-.034*fine+.094*p.y;
}
vec3 membranePass(vec3 colour,vec2 p){
  if(joinIndex!=11||weight<0.)return colour;
  float u=progression;
  float coordinate=membraneCoordinate(p,u);
  float area=E(.004,.202,u)*(1.-E(.786,.999,u));
  float gain=gauss((coordinate+.036)/.22)*area;
  if(gain<.001)return colour;
  float k=E(-.21,1.22,u);
  float z=exp(mix(log(.704),log(21.42),k));
  vec2 q=rot(.31-.49*k)*(p+vec2(.084,-.047))*z;
  q+=vec2(.014,.028)*aperture()*(.38+1.89*abs(coordinate));
  q+=vec2(.29,.18)+.105*flow(vec3(q*.9,.88*t)).xy;
  q.y+=.14*sin(q.x*2.32+.8*t)+.055*sin(q.x*7.15+.5*t);
  float shroud=gain*gauss((coordinate+.086)/.151);
  vec2 cell=floor(q);
  float threads=0.,surf=0.,joint=0.,vesicles=0.;
  for(int i=-1;i<=1;i++)for(int j=-1;j<=1;j++){
    vec2 v=cell+vec2(i,j);
    vec3 code=hash33(vec3(v,47.7));
    vec2 a=v+.66*(code.xy-.5);
    float dist=length(q-a);
    float l=gauss((dist-.054)*68.);
    joint=max(joint,l+.51*gauss(dist*22.));
    vesicles+=gauss((dist-.155*code.z)*66.);
    for(int k1=0;k1<3;k1++){
        vec2 w=v+vec2(k1==0?0.:1.,k1==1?0.:1.);
        vec3 r=hash33(vec3(w,47.7));
        vec2 b=w+.66*(r.xy-.5);
        vec2 d=b-a;
        float g=sat(dot(q-a,d)/dot(d,d));
        vec2 line=q-a-g*d;
        float arc=sin(PI*g)*(.063*sin(g*6.28+9.7*r.z)+.02*sin(g*23.));
        float h=length(line+normalize(vec2(d.y,-d.x))*arc);
        float cover=gauss(h*61.);
        float spiral=.65+.55*sq(cos(52.*g+19.*code.z));
        threads=max(threads,(.58*cover+.16*gauss((h-.028)*78.))*spiral);
        surf=max(surf,gauss(h*14.));
    }
  }
  vec3 w=vec3(q*47.,t*.87);
  float pores=f3(w+flow(w*.38)*.51);
  float deposit=gauss(pores*15.);
  float depth=gauss((coordinate+.018)/.101)*area;
  float spectrin=sat(.38*surf+1.94*threads+1.38*joint+.27*vesicles);
  float height=f3(vec3(q*11.,2.744)+flow(.14*w));
  float lipid=gauss((pores-.09+.29*height)*22.);
  float beads=gauss((height-.094)*17.);
  vec3 lipidColour=vec3(.202,.011,.006)*(.75+.52*height+.18*pores);
  lipidColour+=vec3(.49,.077,.024)*(.104*lipid+.231*beads+.094*deposit);
  colour=mix(colour,lipidColour,sat(.67*depth+.127*gain));
  vec3 sublayer=vec3(.369,.061,.023)*(.49+.81*pores+.48*height)+vec3(.223,.074,.038)*joint;
  colour=mix(colour,sublayer,shroud*spectrin*.87);
  colour+=vec3(.88,.252,.078)*shroud*(.47*threads+.37*joint+.162*vesicles+.057*deposit+.084*surf);
  colour+=vec3(.143,.018,.007)*area*gauss((coordinate+.001+.02*height)*45.);
  return colour;
}
