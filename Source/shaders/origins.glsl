// From an initially continuous light field into the PM caustic network.
// No luminous stars before the first collapse. We light the overdensity as
// a proxy, starting from the same field as the primordial haze.
float matter(vec3 p){
 return mix(textureLod(fieldA,p,0.).x,textureLod(fieldB,p,0.).x,blendField);
}
vec3 scene(vec2 xy){
 vec3 knot=vec3(.6263021,.542969,.720052);
 float clear=E(1.0,3.55,t);
 float start=E(5.06,6.37,filmTime);
 // Extend the flight through the last luminous knot. Distance below
 // stays positive without parking the camera on a near limit.
 float travel=t/8.6;
 float plunge=E(4.72,8.72,t);
 float coal=E(5.42,8.25,t);
 float light=E(7.45,8.36,t);
 float distance=mix(.644,.038,travel)-.056*plunge;
 if(t>7.08){
    float s=(distance-.0075)/.016;
    distance=mix(distance,.0075+.016*log(1.+exp(s)),E(7.08,7.63,t));
 }
 vec3 axis=normalize(vec3(.18*cos(travel*5.8)-.19,.08+.10*sin(4.2*travel),.96));
 vec3 cam=knot+distance*axis;
 vec3 target=knot+vec3(.021,-.020,0.)*(1.-plunge)*(1.-E(7.04,7.84,t));
 xy=rot(.14-.31*travel)*xy;
 vec3 rd=filmray(xy,cam,target,.83+.13*plunge);
 float ds=mix(.00231,.00051,plunge)/max(.6,quality);
 float dist=.012*distance+ds*rng();
 float tr=1.;
 vec3 c=vec3(.0);
 float phi=rng();
 for(int i=0;i<1400;i++){
    if(tr<.006||dist>distance+.39-.36*plunge)break;
    vec3 p=cam+rd*dist;
    vec3 local=p-knot;
    float r=length(local);
    float near=exp(-r*14.);
    vec3 q=local*(9.+40.*plunge)+11.0;
    vec3 turb=flow(q*5.+.08*t);
    vec3 field=p+(.00125+.0019*near)*turb;
    float gas=matter(field);
    float detail=n(field*920.+turb*2.8);
    // Two finer scales of the same gravitational field follow the
    // displacements of the parent filament. Dense peaks are warm,
    // tenuous sheets scatter at a shallow angle.
    float vein=matter(field*3.72+.0132*turb);
    float central=matter(field*8.92+.0048*turb);
    float fine=sat(1.32*vein+.75*central);
    float delta=gas-matter(field+vec3(.0018,.0012,-.0009));
    float plasma=matter(p*.55+vec3(0.,0.,.031*t));
    float clouds=(plasma-.163)*8.+fn(p*13.+turb*.18,3,.53);
    float e=pow(sat(.50+clouds*.43),3.);
    float veil=(1.-clear)*max(.0,1.+clouds)*7.;
    vec3 early=mix(vec3(.35,.06,.018),vec3(1.30,.74,.30),sat(e*1.4+.12));
    early=mix(early,vec3(1.9,1.92,2.15),ramp(.82,1.46,e+.17));
    early*=.68+.35*e;
    float low=ramp(.055,.23,gas);
    vec3 fineP=field*355.+turb*1.76;
    float folds=f3(fineP)+.22*f3(fineP*5.);
    float ridge=gauss((folds-.085)*10.);
    float selvedge=(.10+1.74*ridge+2.95*pow(sat(folds+.437),5.));
    float caustic=ramp(.35,.67,gas)*ramp(.9,.47,gas)*gauss(17.*(gas-.44-.11*folds));
    float mask=max(0.,gas-.13);
    float br=(.044*low+.47*mask+40.*pow(mask,2.94)+2.75*caustic)*(.07+1.89*detail)*selvedge;
    vec3 colour=mix(vec3(.055,.134,.34),vec3(.35,.61,.92),ramp(.12,.51,gas));
    colour=mix(colour,vec3(1.2,.69,.36),ramp(.42,.79,gas));
    float glue=(.3+.7*gauss((dist-distance)*5.));
    float mass=br*glue*mix(.12,1.,clear);
    float lace=gauss((gas-.376-.173*folds+.061*delta)*51.);
    mass*=max(.3,.68+1.47*fine+1.27*delta+.55*lace);
    float grains=exp(clamp(6.1*vein+3.7*central-2.64,-3.,3.16));
    mass+=grains*(.81+.71*ridge)*glue*mask*clear*(1.-coal);
    colour+=vec3(.069,.076,.091)*lace+.13*vec3(.57,.31,.09)*ramp(.54,.89,fine);
    vec3 j=mass*colour*.88;
    float weight=.85*mass;
    if(coal>.0){
        float spinphase=.8*coal/((r+.012)*16.);
        vec3 d=local*45.;
        d.xz=rot(spinphase)*d.xz;
        d.xy=rot(-.7)*d.xy;
        vec3 whorl=d+flow(d*2.5+5.)*.19;
        float f=f5(whorl*4.);
        float f2=fn(whorl*16.,3,.58);
        float dust=exp(-1.5*length(d*vec3(1.,2.,1.)))*exp(4.8*f+1.2*f2);
        float filaments=gauss((f+.12+.13*f2)/.089);
        float cobweb=fn(whorl*61.+1.27*flow(whorl*19.),4,.59);
        float thin=gauss((f+.076+.18*f2+.052*cobweb)*37.);
        float density=dust*(.109+1.41*filaments+.84*thin)*exp(1.08*cobweb)*coal;
        float backlit=ramp(.7,-.75,dot(rd,normalize(local)));
        weight+=density*(59.*backlit+17.*thin)*E(6.23,7.71,t);
        j=mix(j,j*.037,coal)+density*(vec3(.56,.25,.084)*(1.36+1.89*filaments)+vec3(.26,.52,1.04)*max(.0,f2+.38)*3.)*(.28+.00155/(r*r+.00022));
        weight+=density*42.;
    }
    c+=tr*ds*(early*veil+j*2.5);
    tr*=exp(-ds*(veil+weight+.48));
    dist+=ds;
 }
 float h=length(cross(rd,knot-cam))/(distance+.0001);
 float fire=ramp(6.56,7.91,t);
 float spread=.001+.048*pow(fire,5.)+.234*light;
 c+=vec3(1.21,.625,.226)*fire*psf(vec2(h,0),spread);
 // The gas stays visible behind the first expanding ionized front.
 // Subsequent close views draw on the Sun for the detail of the photosphere.
 float edge=.004+.62*E(7.37,8.81,t);
 // The illuminated filaments keep expanding together with the rim.
 vec2 moving=xy*exp(-.69*(t-7.975));
 vec3 shell=vec3(moving,1.)/(.42+length(moving));
 float fac=f5(shell*4.6+.59*flow(shell*8.)-.37*t);
 float shellDist=h-.063*fac*light;
 float wake=gauss((shellDist-edge)/(.019+.23*edge));
 float front=E(edge+.19,edge-.027,shellDist);
 vec3 milk=mix(vec3(.159,.38,.932),vec3(1.34,.641,.18),sat(.47+fac));
 c+=milk*light*(.094*front+.33*wake)*exp(1.97*fac);
 c+=vec3(.69,.83,1.22)*light*.41*exp(-h*5.53);
 if(clear<.999){
    vec3 at=vec3(xy*(2.25-.52*t),t*.43)+vec3(27.6,1.,-4.);
    at.xy-=vec2(.09,-.06)*t;
    vec3 rip=flow(at*1.32+3.);
    vec3 sp=at+(.51+.064*t)*rip+.061*flow(at*7.);
    float layer=fn(sp*3.67,7,.62);
    float temp=fn(sp*1.78,6,.56)+.5*layer+.36*xy.x+.48*xy.y;
    float lit=exp(4.16*temp-1.4)*(.21+.77*sat(1.22-length(xy)));
    vec3 grad=mix(vec3(1.29,.21,.055),vec3(1.09,.77,.56),ramp(-.26,.58,temp));
    grad=mix(grad,vec3(.64,.84,1.38),ramp(.49,1.19,temp));
    float silk=gauss((layer-.10)*13.)*.041+gauss((layer-.09)*3.6)*.033;
    float v=fn(19.3*sp+2.7*rip+5.54*layer,4,.57);
    float drift=gauss((layer+.12*v-.137)*22.);
    vec3 photons=grad*((lit+silk)*(.74+.41*ramp(-.31,.17,v)+.36*drift))+
       vec3(.049,.011,.004)*exp(1.76*v);
    c=mix(photons,c,.013+.987*clear);
 }
 return c*start*start;
}
