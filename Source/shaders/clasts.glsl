// The last few body lengths of approach are in a freely moving frame.
// Each group drifts and spins independently. Solids are traced, including
// smaller impacting chips and half-buried craters with a raised lip.
float clast(vec3 p, vec3 axis,vec3 grain,float rad){
    vec3 q=p/axis;
    float g=length(q)-.866;
    float a=dot(q,normalize(vec3(.70,-.32,-.55)));
    float c=dot(q,normalize(vec3(-.23,.97,.24)));
    g=max(g,max(abs(a-.145)-.659,abs(c+.129)-.638));
    vec3 x=grain+p*2.36;
    float macro=f3(x);
    float frac=abs(fn(x*2.96,3,.57));
    g+=.271*macro+.115*frac;
    g=max(g,dot(q,normalize(vec3(.21,.38,.82)))-.702+.13*macro);
    // Scalloped radial depression on one exposed face.
    float r=length((p/axis)-vec3(.626,.31,.333));
    float lip=gauss((r-.236)/.036);
    g+=.119*gauss(r/.167)-.036*lip;
    if(g<.092){
      g+=.041*f3(x*9.9)+.017*abs(fn(24.03*x,4,.51));
      g+=.006*f3(x*64.)*ramp(.02,.099,rad);
      // A broken plane through the body exposes a second, pitted stratum.
      if(rad>.052&&g<.028){
        float bed=dot(q,normalize(vec3(-.37,.57,.74)))+.09*macro;
        float exfoliation=.45+.55*f3(.6*x);
        g+=gauss((bed+.11+frac*.05)*46.)*(.013+.014*exfoliation);
        float bowl=length(q-vec3(.535,-.24,-.51));
        g+=.040*gauss(bowl/.088)-.018*gauss((bowl-.116)/.017);
        float pits=ramp(.09,.48,f3(8.55*x+.21*flow(3.12*x)));
        g+=.014*pits*pits-.0027*ramp(.08,.39,f3(x*54.3));
      }
    }
    return g;
}
vec3 clastLight(vec3 p,vec3 axis,vec3 g,vec3 dir,vec3 key,float size){
    float eps=mix(.012,.0017,ramp(.01,.105,size));
    vec2 e=vec2(1.,-1.)*eps;
    vec3 N=normalize(e.xyy*clast(p+e.xyy,axis,g,size)
                    +e.yyx*clast(p+e.yyx,axis,g,size)
                    +e.yxy*clast(p+e.yxy,axis,g,size)
                    +e.xxx*clast(p+e.xxx,axis,g,size));
    vec3 blanket=normalize(p/(axis*axis));
    vec3 x=p+g;
    vec3 fine=flow(x*187.)+.51*flow(x*431.);
    N=normalize(N+.32*fine+.22*blanket);
    float occ=1., sunlight=1., d=.014;
    for(int i=1;i<9;i++){
       float v=clast(p+key*d+N*.005,axis,g,size);
       sunlight=min(sunlight,sat(4.9*v/d));
       float localHeight=clast(p+blanket*d,axis,g,size);
       occ-=max(.0,d-localHeight)*(.112/d);
       d*=1.73;
    }
    float ang=max(.0,dot(N,key));
    float vein=fn(x*17.+flow(11.*x)*.72,5,.51);
    float micro=f5(x*91.);
    float seam=gauss(vein*55.)*ramp(.2,.65,micro);
    float inclusion=gauss((micro-.084)*19.)*ramp(.29,.62,vein);
    float mineral=.76+.21*vein+.18*micro+.39*fine.x;
    float silicate=max(.019,mineral+2.3*inclusion-.46*seam);
    vec3 salt=mix(vec3(.39,.303,.229),vec3(.32,.257,.24),ramp(-.37,.27,vein));
    vec3 tint=vec3(1.73,1.14,.69)*ang*sunlight*sat(dot(blanket,key)+.42);
    vec3 fill=vec3(.018,.031,.072)*(.68+.48*N.y);
    fill+=vec3(.051,.035,.029)*(.32+.58*max(.0,dot(N,-dir)));
    float glint=pow(sat(dot(normalize(key-dir),N)),24.)*sunlight;
    vec3 L=sat(occ)*silicate*salt*(fill+tint);
    L+=vec3(.92,.71,.54)*glint*sat(2.*inclusion+.043)*3.2;
    float radial=ramp(.021,.116,size);
    float veinMask=gauss((dot(p/axis,normalize(vec3(-.37,.57,.74)))+.11+.073*f3(2.36*p+g))*19.);
    float felsic=ramp(-.12,.16,vein+.13*fine.z+.30*veinMask);
    float ragged=fn(61.*x+1.29*flow(7.6*x),4,.64);
    vec3 pigment=mix(vec3(.66,.62,.57),vec3(1.26,1.27,1.33),felsic);
    float oxide=ramp(.18,.55,vein+ragged*.18);
    pigment*=mix(vec3(1.),vec3(1.,.63,.39),oxide*.82);
    vec3 quartz=vec3(.95,.79,.57)*(.38+.91*ragged);
    float faces=pow(sat(dot(normalize(key-dir),normalize(N-.27*fine))),79.);
    L=mix(L,L*pigment*(.85+.22*ragged)+quartz*sunlight*(.12*ang*veinMask+.42*faces),radial);
    return max(L,vec3(0.));
}
// Four passages in the local frame of the stream. The near velocity at
// every pass is continuous with the approach from high in the disk. A
// logarithmically compressed range keeps the large-scale disk tractable.
// A clast is an opaque surface in the SAME visibility integral as the gas.
float rockRange(float dt,float velocity){
 float tail=max(.0,-dt-.092);
 return 1.-dt*velocity+(1.21+.282*tail)*tail*tail;
}
vec3 streamPath(int i,vec3 start,vec3 vel,float dt,float now){
 float depth=rockRange(dt,vel.z);
 vec3 pos=start+vel*dt;
 if(dt<-.01){
    vec2 plane=pos.xy/(1.-vel.z*dt);
    float turn=now-35.;
    vec2 lane;
    if(i==0){
       lane.x=.493-.214*turn;
       lane.y=.33*lane.x-.094-.094*sin(.92*turn+.16);
    }else if(i==1){
       lane.x=-.51+.173*turn;
       lane.y=.22*lane.x+.117+.081*sin(turn*.84);
    }else if(i==2){
       lane.x=.127+.118*turn-.019*turn*turn;
       lane.y=.205-.049*turn-.014*turn*turn;
    }else{
       lane.x=.621-.20*turn;
       lane.y=.34*lane.x-.169+.065*cos(1.38*turn);
    }
    // Follow the oblique ridge first, then emerge into the foreground.
    vec2 axis=mix(plane,lane,E(.062,1.68,-dt));
    pos=vec3(axis*depth,-depth);
 }
 return pos;
}
void debris(vec2 xy,vec3 eye,vec3 viewer,inout float nearT,inout vec3 L){
    float now=filmTime;
    if(now<33.78||now>40.79)return;
    float front=82.;
    vec3 light=vec3(0);
    vec2 lens=.00138*aperture();
    vec3 rd=normalize(vec3(xy-lens,-1.));
    int nHit=-1;
    for(int i=0;i<4;i++){
       float a=now-(i==0?38.08:i==1?38.821:i==2?38.46:39.162);
       vec3 start=i==0 ? vec3(-.366,-.176,-1.) : i==1?vec3(.431,.174,-1.):
                  i==2 ? vec3(.046,-.277,-1.) : vec3(-.647,.14,-1.);
       vec3 vel=i==0 ? vec3(-.385,-.061,1.58) : i==1?vec3(.332,.086,1.73):
                i==2 ? vec3(-.413,-.291,1.762):vec3(-.588,.195,1.53);
       float baseR=i==0?.218:i==1?.183:i==2?.061:.119;
       vec3 body=streamPath(i,start,vel,a,now);
       if(body.z>1.7||body.z< -58.)continue;
       // Reject entire swarms outside a tight bound, leaving time for the
       // microfractures and cast shadows where the rock covers the frame.
       vec3 rel0=vec3(lens,.0)-body;
       vec2 cluster=sphere(rel0,rd,1.97+abs(a)*.52);
       if(cluster.y<0.||cluster.x>front)continue;
       for(int j=0;j<37;j++){
          int n=i+4*j;
          vec3 s=hash33(vec3(n+1,7,33));
          vec3 k=hash33(vec3(n+23,16,9));
          vec3 pos=body;
          float r=baseR;
          if(j>0){
             float farTail=ramp(.31,2.62,-a);
             float scatter=j<21?.264+.434*k.x:.61+1.12*k.x;
             vec3 wake=normalize(s-.50)*scatter+(k-.5)*a*.39;
             wake.xz=rot(.46*farTail)*wake.xz;
             pos+=wake;
             r*=.022+.204*pow(k.z,4.);
          }
          if(pos.z>r||pos.z< -58.)continue;
          vec3 rel=vec3(lens,.0)-pos;
          vec2 b=sphere(rel,rd,r*1.35);
          if(b.x<0.||b.x>front||b.x>nearT*22.)continue;
          mat3 turn=mat3(1.);
          vec3 pivot=normalize(k-.5);
          float angle=(a+.28)*(.63+1.83*s.x)+1.24*s.z;
          for(int m=0;m<3;m++)turn[m]=spin(turn[m],angle,pivot);
          vec3 lo=turn*rel/r;
          vec3 ray=turn*rd;
          vec3 axis=vec3(1.15+.08*s.x,.58+.26*s.y,.59+.31*s.z);
          float h=b.x/r;
          float farT=min(b.y,front)/r;
          vec3 g=81.*s;
          float epsilon=mix(.0098,.00096,ramp(.017,.085,r));
          for(int jj=0;jj<124;jj++){
             vec3 p=lo+ray*h;
             float S=clast(p,axis,g,r);
             if(S<epsilon){
                front=h*r;
                float distant=ramp(2.71,15.9,front);
                vec3 sun=normalize(vec3(-pos.x,-pos.y+.18,-.245-.63*distant));
                light=clastLight(p,axis,g,ray,turn*sun,r);
                light+=vec3(.021,.014,.009)*distant;
                nHit=n;
                break;
             }
             h+=max(.00039,.43*S);
             if(h>farT)break;
          }
       }
    }
    if(nHit<0)return;
    float mid=min(1.61*length(eye),eye.y/max(.01,-viewer.y));
    float along=mid*(1.-exp(-front*.193));
    if(along>=nearT)return;
    // Residual suspended dust along the line of sight to the swarm.
    // It catches warm light in front of the silhouette, never sky detail.
    float haze=1.-exp(-.0019*front*front);
    vec3 mist=mix(vec3(.011,.014,.019),vec3(.087,.055,.036),gauss(length(xy)/.45));
    light=mix(light,mist,haze*.67);
    nearT=along;
    L=light;
}
