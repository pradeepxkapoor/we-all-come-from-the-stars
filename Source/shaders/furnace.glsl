// An interpretive false-opacity view inside a burning shell. Axisymmetric
// overturning cells strain a turbulent material sheet. Core light is local.
vec4 stateOfGas(vec3 uv){
   return mix(textureLod(fieldA,uv,0.),textureLod(fieldB,uv,0.),blendField);
}
vec3 scene(vec2 xy){
 float u=sat((t-13.52)/5.21);
 float a=E(13.56,18.9,t);
 float fall=(t-13.62);
 xy=rot(-.42+.84*a)*xy;
 vec3 eye=vec3(.36*cos(t*1.11),.24*sin(t*.84),3.04-.36*fall-.38*a);
 vec3 rd=filmray(xy,eye,vec3(.24*sin(1.61*t),.075,0.),.69);
 vec3 c=vec3(0);float tr=1.;
 float ds=.012/max(.32,quality);
 float dist=.012+rng()*ds;
 float closeMask=E(16.97,18.19,t);
 vec3 axis=normalize(vec3(-.43,.92,-.091));
 for(int i=0;i<1050;i++,dist+=ds){
    if(tr<.008||dist>4.45)break;
    vec3 p=eye+rd*dist;
    float r=length(p);
    vec3 v=normalize(p);
    float theta=dot(v,axis);
    vec3 m=spin(p,.78*r+.45*theta+sin(.68*fall)*.41+.18*fall,axis);
    vec3 currents=flow(m*1.42+vec3(.19*fall,-.36*fall,.08*fall));
    vec3 strain=flow(m*3.93+1.3*currents+axis*(.15*fall));
    vec3 q=m+.48*currents+.092*strain;
    float temp=f3(q*3.2+fall*.067);
    vec3 P=q+.083*flow(q*7.);
    float stretch=fn(P*10.+vec3(.26*t,.23*t,.96*temp),5,.53);
    float low=fn(P*2.+9.,3,.53);
    float f=stretch*.34+temp+low;
    float d=r+.65*f+.105*currents.z;
    float filament=gauss((d-(2.04-.26*fall)-.057*stretch)*34.);
    float tongue=gauss((d-(1.64-.21*fall))*9.6);
    float layer=gauss((d-1.41+.155*fall)*2.3);
    float twist=gauss((f-.098)*17.);
    float g=gauss((r-2.85+.184*fall)*1.14);
    float rho= .026+.98*layer+.53*twist+.41*g+.74*tongue+filament*1.6;
    float optical=(.29+rho*2.3)*(.21+.99*ramp(-.24,.19,temp));
    float flame=exp(2.23*temp+1.92*stretch);
    float crest=fn(54.*q+9.*strain+1.4*stretch,4,.58);
    float lace=gauss((f-.05-.18*crest)*33.);
    float sm=gauss((d-1.70+.138*fall+.23*low)*43.);
    float pulse=gauss((twist-.83+crest)*5.);
    float focus=exp(min(2.18,4.6*crest+1.4*temp));
    float energy=flame*focus*(.022*g+.29*tongue+filament*2.43+.12*pulse+.017*layer+3.2*sm+1.51*lace);
    energy*=.045+1.56*gauss((low-.123)*6.)+.27*ramp(.1,.61,stretch);
    float T=sat(.24-.10*r+.58*layer+.13*twist+.18*stretch+.20*temp);
    vec3 plasma=mix(vec3(.74,.046,.003),vec3(2.,.54,.031),ramp(.12,.66,T));
    plasma=mix(plasma,vec3(1.6,1.62,1.7),ramp(.7,1.,T));
    vec3 radiation=vec3(.32,.007,.001)*rho*.022+.036*vec3(.82,.14,.014)/(dot(p,p)+.067);
    // Turn with the burning shell and thread the local MHD cube along it.
    // The shot's evolution comes from snapshots of one flow, with only
    // sub-grid contrast and the global shell geometry added here.
    vec3 uv=.38*spin(p,.26*theta+.19*r,axis)+vec3(.267,.417,.219);
    uv+=.015*currents+.004*strain;
    vec4 gas=stateOfGas(uv);
    float delta=(gas.x-.5)*2.18;
    float up=(gas.w-.5)*2.10;
    float current=gas.y;
    float vort=gas.z;
    float cusp=gauss((delta-.28-.11*stretch)*9.7);
    float pinch=ramp(.24,.79,current)*ramp(.28,.72,vort);
    float cool=gauss((delta+.53)*2.43)*ramp(.23,.62,-up);
    float seam=gauss((up+.21+.10*temp)*15.);
    float hotSpot=ramp(.11,.91,up)*ramp(.12,.98,delta);
    float glow=.34+.49*a;
    float membrane=(cusp+.34*seam)*(.06+current*2.7+vort*1.3);
    float lightCore=exp(min(3.,delta*1.45+.83*temp+1.53*stretch));
    float streamers=(.84+.76*crest+.31*stretch)*(.74*current+.26*vort);
    float strand=gauss((current-.51+.17*crest)*18.)*ramp(.25,.63,vort);
    vec3 ember=vec3(.52,.031,.004);
    vec3 white=vec3(1.14,.86,.39);
    vec3 hot=mix(ember,vec3(1.68,.32,.012),.58+.38*delta);
    hot=mix(hot,white,ramp(.34,.95,up+pinch*.36));
    float broadLight=.14*hotSpot+.098*membrane+.72*streamers*streamers;
    vec3 local=hot*lightCore*(.027+broadLight+.72*pinch)*(.83+.66*layer);
    local+=white*strand*(.48+1.29*pinch)*ramp(.0,.66,up+.4);
    local+=vec3(1.68,.18,.014)*seam*streamers;
    local*=.78+.53*gauss((r-1.93+.17*fall)*2.2);
    // Currents carry cold absorbing wakes beside hot folds.
    vec3 finePos=uv*173.+flow(uv*49.)*4.61+vec3(1.15*up,-2.27*current,delta);
    float fold=fn(finePos+strain*2.53,4,.62);
    float border=gauss((delta-.16-.138*crest-.09*fold)*26.);
    float thread=gauss((current+.139*fold-.44-.11*crest)*42.);
    float activity=(.13+.8*up*up+.61*current)*(.18+.37*layer+.35*g);
    local+=activity*(.22+1.31*hotSpot+.51*current)*(thread*hot+border*white*.84)*exp(2.01*fold);
    energy*=max(.23,.79+.61*fold+.48*thread+.29*border);
    vec3 j=plasma*energy*clamp(.62+.74*delta+.92*current,.21,1.69)+radiation+local*glow;
    optical=optical*.53+cool*2.28+.11+.86*hotSpot+.41*membrane+.82*vort;
    optical+=cool*(.72+.96*border)+thread*vort*1.72;
    j*=1.-.79*cool;
    j*=.67+.46*smoothstep(-.25,.27,stretch);
    float nearGate=mix(ramp(.026,.33,dist),ramp(.077,.76,dist),closeMask);
    j*=nearGate;optical*=.68+.32*nearGate;
    c+=ds*tr*j*(1.84-.62*a);
    tr*=exp(-ds*optical);
 }
 c*=mix(1.47,.43,ramp(0.,.67,u));
 return c/(1.+closeMask*.28*luma(c));
}
