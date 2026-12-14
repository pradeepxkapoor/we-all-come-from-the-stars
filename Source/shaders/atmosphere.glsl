// Banks of vapour beneath the camera. The density is fixed in 3-space,
// shared by both shots. Each optical sample also takes a cone of sun rays.
float bankField(vec3 p,float detail){
    vec3 a=p*vec3(2.91,4.78,3.21)+vec3(1.21,1.12,.17);
    vec3 b=flow(a*.76);
    vec3 v=a+1.13*b;
    float cell=fn(v,4,.53);
    float gap=abs(p.x-.36*p.z+.072+.08*sin(p.z*5.)+.17*(b.z-.3*b.x));
    float thickness=.252+.201*cell+.072*f3(a*.64)+.088*b.y;
    thickness*=.45+.67*smoothstep(.045,.52,gap);
    float hull=thickness-abs(p.y-.078*b.x-.022*sin(p.x*7.+p.z*3.));
    // An eroded, winding gap away from the direction of travel. This
    // lets the golden horizon show through the lower boundary first.
    float pass=.118+.14*ramp(-.48,-1.26,p.z)-.17*cell;
    hull=min(hull,gap-pass+.23*smoothstep(-.21,.05,p.z));
    // A narrow clear channel runs down through the bank. A little sky
    // remains between these two banks through the full descent.
    float channel=length(vec2((p.x-.057+.16*p.z-.05*cell)*1.26,(p.z-.114)*.92));
    hull=min(hull,channel-.178+.099*cell+.106*b.x);
    hull+=.041*fn(a*2.23+v,4,.53);
    if(hull<-.195)return .0;
    float erosion=fn(4.31*v+1.4*flow(a*2.66),3,.56);
    hull+=.110*erosion;
    if(detail>.0 && hull>-.088){
       float torn=fn(19.8*a+6.3*b+1.43*flow(v*8.),4,.52);
       hull+=.041*torn+.014*fn(82.*a+7.4*b,3,.57);
    }
    float core=ramp(-.059,.153,hull);
    return core*max(.0,.72+.40*cell+.23*erosion);
}
vec3 atmosphereDive(vec3 behind,vec2 plane){
    if(t<48.48||t>50.43)return behind;
    float clock=t-49.58;
    // Use a single moving air column for both views. Carry the bank's
    // near edge sideways while the water first appears in the gap.
    float track=clock*gauss(clock/.291);
    float fall=clock+.042*track;
    vec3 o=vec3(-.017+.407*clock+.154*track,.019-1.30*fall,.14-clock*2.67-.198*track);
    vec2 xy=rot(.14)*plane;
    vec3 d=normalize(vec3(xy.x,xy.y-.205+.058*E(49.26,50.24,t),-1.));
    vec3 lit=normalize(vec3(-.38,.171,-.918));
    float mu=sat(dot(lit,d));
    float swell=E(48.97,49.38,t)*(1.-E(49.84,50.29,t));
    if(swell<.0001)return behind;
    float stepSize=.024/max(.66,quality);
    float z=.006+rng()*stepSize;
    float tr=1.;
    vec3 acc=vec3(0);
    float solar=.49*pow(mu,6.)+.88*pow(mu,23.)+1.12*pow(mu,154.);
    // Distant aerial perspective shifts from orbital blue to warm peach.
    float distant=E(49.06,49.55,t)*(1.-E(49.74,50.25,t));
    vec3 sky=mix(vec3(.16,.235,.33),vec3(.69,.378,.186),ramp(.23,-.20,d.y));
    behind=mix(behind,sky+.45*solar*vec3(1.,.74,.38),.18*distant);
    float drift=ramp(-.72,.12,d.y+.21);
    float blueHour=ramp(49.66,49.17,t);
    for(int i=0;i<298 && z<3.32 && tr>.002; i++,z+=stepSize){
        vec3 p=o+z*d;
        if(abs(p.y)>.76)continue;
        float rho=bankField(p,1.);
        if(rho<.0003)continue;
        float depthWeight=smoothstep(.026,.255,z);
        float a=1.-exp(-rho*stepSize*12.67*swell*depthWeight);
        float tau=.0;
        vec3 ds=lit;
        float stepL=.034;
        float path=.011;
        float scramble=rng()-.5;
        for(int s=0;s<6;s++){
           vec3 q=p+ds*(path+stepL*(.50+.58*scramble));
           tau+=stepL*bankField(q,0.);
           path+=stepL;stepL*=1.71;
        }
        tau*=12.64;
        float horizon=ramp(-.31,.392,p.y+.16*fn(p*3.7,3,.56));
        float primary=exp(-tau);
        float bounce=exp(-.29*tau);
        float fill=exp(-.084*tau);
        vec3 ambient=mix(vec3(.012,.029,.064),vec3(.113,.165,.24),horizon);
        ambient*=.78+.23*drift;
        vec3 silver=vec3(1.22,.814,.463)*(.33+solar)*primary;
        vec3 scatter=vec3(.54,.302,.173)*(.36+solar*.41)*bounce+vec3(.035,.039,.059)*fill;
        float puff=1.-exp(-rho*5.1);
        vec3 colour=ambient*(.46+.65*fill)+silver*(.86+.27*puff)+scatter*(.81+.44*puff);
        colour*=mix(vec3(1.),vec3(.52,.76,1.04),blueHour);
        colour=mix(colour,sky,.11*smoothstep(.36,3.2,z));
        acc+=tr*a*colour;
        tr*=1.-a;
    }
    return tr*behind+acc;
}

vec2 bankRay(vec2 p){
   // Arc towards the light on the port side of the break. Turn the
   // entire lens, so the wake, cloud rim and horizon travel together.
   float yaw=-.060*E(45.11,45.659,filmTime)+.122*E(45.633,45.973,filmTime)
             -.062*E(45.981,46.905,filmTime);
   vec3 ray=vec3(p,1.);
   ray.xz=rot(-yaw)*ray.xz;
   return ray.xy/ray.z;
}
