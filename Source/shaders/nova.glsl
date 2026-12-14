// Stellar death. The cached gas stores compression, pressure, ejecta fraction,
// speed. Advect fine structure with the expanding shock. The red/blue bands are
// interpretive emission colours, influenced by the tracer and local pressure.
// Light travelling through material lost before the explosion. A warped
// belt broken into dense knots and two faint wind lobes. Pressure in
// the Euler volume controls which pieces are heated by the actual ejecta.
// The holes between the knots keep the receding shock visible through it.
vec4 oldWind(vec3 p,float age,vec4 gas,float burst){
    float R=length(p);
    if(R<.30||R>.934)return vec4(0);
    vec3 d=p/R;
    vec3 ax=normalize(vec3(-.29,.88,.284));
    float lat=dot(d,ax);
    float nu=R*sqrt(max(.0001,1.-lat*lat));
    vec3 warp=flow(4.27*d+vec3(3.17,.41,-2.63));
    float waist=lat*R+.052*warp.z-.029*dot(d,vec3(1.,0.,.6));
    float old=.554+.051*warp.x+.049*p.x+.048*lat;
    float flare=nu-old+.21*abs(lat);
    float wall=abs(waist);
    if((wall>.154||abs(flare)>.158)&&abs(flare)>.136)return vec4(0);
    vec3 uv=p*21.9+warp*1.5;
    float folds=fn(uv,4,.59);
    float narrow=fn(uv*3.7+flow(uv),3,.62);
    float r=nu-old+.013*folds+.0034*narrow;
    float h=waist+.012*folds;
    float wide=exp(-sq(r/.051)-sq(h/.045));
    float rope=exp(-sq((r+.008*narrow)/.013)-sq((h+.016*folds)/.011));
    float ridge=gauss((flare+.025*folds+.013*narrow)*39.)*gauss((wall-.28)*6.);
    float tuft=exp(clamp(4.1*folds+2.69*narrow,-4.,2.72));
    float coverage=ramp(-.38,.24,fn(d*8.9+.91*warp,4,.58));
    float dust=(.16+1.28*coverage)*tuft*(.37*wide+1.4*rope+.026*ridge);
    // Time-compressed light echo, followed by impact of the slower gas.
    float echo=gauss((age-.83-1.97*(R-p.z)-.19*warp.x)/.76);
    float pressure=ramp(.017,.27,gas.y);
    float blaze=(.53+gas.w)*pressure*ramp(.65,.132,gas.z);
    float front=gauss((gas.y-.183)*7.2)*pressure*(1.-gas.z);
    float hum=E(.18,1.7,age)*(1.-.83*pressure);
    vec3 lit=vec3(.026,.057,.132)*hum+vec3(.276,.133,.077)*echo;
    lit+=vec3(1.48,.19,.052)*blaze+vec3(.76,1.05,1.8)*front;
    vec3 ion=vec3(.124,.349,.633)*ridge*(.164+.83*tuft)*echo*(.39+.63*coverage);
    return vec4(dust*lit*1.54+ion,(.38+.81*pressure)*dust)*E(.19,.72,age);
}
vec3 scene(vec2 p){
 float age=max(.0,t-25.35);
 float a=sat(age/8.37);
 float k=20.*pow(a,.72);
 float phase=ramp(.28,3.1,age);
 float through=E(4.3,8.55,age);
 float advance=E(.74,4.92,age)*(1.-E(4.92,7.83,age));
 float d=mix(2.72,1.83,phase)-1.42*through-.097*advance;
 float radius=.135+.034*k;
 vec3 cam=vec3(.0,.0,d);
 vec3 target=vec3(.057*cos(a*5.),-.045,.0)*E(-.01,.66,age)+vec3(.28,.17,.0)*through;
 mat3 M=aim(cam,target);
 vec3 rd=M*normalize(vec3(p,1.20-.36*through));
 vec3 nd=rd;
 nd.xz=rot(.19*a+.31)*nd.xz;
 nd.yz=rot(.27)*nd.yz;
 vec3 bg=sky(nd,.6)*vec3(.8,.96,1.25)*(.09+.26*phase);
 float r0=length(cross(rd,cam));
 vec3 ro=cam;
 ro.xz=rot(-.22+.64*a+.112*advance)*ro.xz;rd.xz=rot(-.22+.64*a+.112*advance)*rd.xz;
 ro.yz=rot(-.32+.24*a)*ro.yz;rd.yz=rot(-.32+.24*a)*rd.yz;
 vec2 b=sphere(ro,rd,min(1.47,max(.81,.41+.063*k)));
 float core=exp(-9.9*age);
 vec3 c=vec3(0);
 float Tr=1.;
 float ds=clamp(radius*.009/max(.2,quality),.0016,.017);
 float st=max(0.,b.x)+ds*rng();
 float z=radius;
 for(int i=0;i<1500;i++,st+=ds){
    if(st>b.y||Tr<.005)break;
    vec3 v=ro+rd*st;
    float r=length(v);
    vec3 axis=normalize(v);
    float pole=dot(axis,normalize(vec3(.82,.38,.45)));
    float sector=ramp(-.25,.26,fn(axis*2.44,4,.57));
    float tip=pow(abs(pole),18.)*(.10+.52*ramp(-.20,.15,fn(axis*16.,4,.57)));
    float jets=1.+tip+.28*(sector-.42)+.08*fn(axis*12.,4,.54);
    vec3 h=v/(z*jets);
    vec3 w=flow(h*4.1+vec3(.17*a,3.1,0.));
    vec3 q=h+.125*w+.039*flow(19.*h+1.6*w);
    // Sample nearby time slices on either side of a moving material shell.
    vec3 pos=q*z; if(max(abs(pos.x),max(abs(pos.y),abs(pos.z)))>.982)continue;
    vec4 x=textureLod(fieldA,.5+.5*pos*(1.-.032*blendField/max(.12,z)),0.);
    vec4 y=textureLod(fieldB,.5+.5*pos*(1.+.032*(1.-blendField)/max(.12,z)),0.);
    vec4 g=mix(x,y,blendField);
    if(r>.3&&r<.94&&age>.19){
       vec4 windGas=oldWind(v,age,g,z);
       c+=Tr*windGas.rgb*ds;
       Tr*=exp(-ds*windGas.a);
    }
    if(g.y<.017)continue;
    vec3 nrm=normalize(v);
    vec3 fp=q*vec3(23.,24.,28.)+2.3*flow(q*8.);
    float knots=fn(fp,5,.61);
    float fine=fn(fp*3.4,3,.56);
    vec3 skin=triplanar(plate,q*.34+.5,nrm,.7);
    float sub=clamp(luma(skin)*6.5+.12,.16,3.1);
    float lace=gauss((knots+.34*fine-.16)/.065);
    float fingers=exp(clamp(4.25*knots+1.35*fine,-4.,2.2))*sub*(.09+lace*2.5);
    float window=ramp(-.28,.23,fn(q*4.8+53.,4,.6));
    fingers*=.048+window*window*1.62;
    float rho=exp2(9.6*g.x)-1.;
    float sheet=gauss((g.z-.45+knots*.29)/.070);
    float rim=gauss((g.y-.265-.10*(1.-phase)+knots*.20)/.042)*(1.-g.z);
    float shocked=ramp(.04,.34,g.y);
    float dense=pow(max(.0,rho),1.45)*(.08+.92*shocked);
    float source=(dense*(.005+.013*g.z)+sheet*1.8+rim*.87)*fingers;
    float warm=sat(.28+g.z*.48+.44*knots+.66*(g.x-.25)+.18*w.y);
    vec3 cool=mix(vec3(.18,.13,.56),vec3(.015,.45,.78),sat(.95+1.65*w.z));
    vec3 amber=mix(vec3(1.7,.118,.027),vec3(1.49,.52,.18),sat(.52+knots+.52*w.z));
    vec3 tint=mix(cool,amber,ramp(.30,.67,warm));
    tint=mix(tint,vec3(1.0,.92,.88),.23*ramp(.45,.69,g.x)+.12*sheet);
    tint=mix(vec3(1.,.71,.43),tint,phase);
    float opacity=(.0016+.005*(1.-phase))*rho+.19*source;
    // Separate the cold upstream gas from the hot shocked wind. Detect
    // the outer pressure jump, not a new hand-drawn concentric sphere.
    float swept=(1.-ramp(.012,.135,g.z))*ramp(.017,.296,g.y);
    vec3 up=axis*(.006+.011*z);
    float nextP=mix(textureLod(fieldA,.5+.5*(pos+up)*(1.-.032*blendField/max(.12,z)),0.).y,
                    textureLod(fieldB,.5+.5*(pos+up)*(1.+.032*(1.-blendField)/max(.12,z)),0.).y,blendField);
    float jump=swept*ramp(.047,.267,g.y-nextP)*(.11+1.39*window)*(.31+1.06*sub);
    float skinLine=gauss((knots-.11+.23*fine)*16.5);
    vec3 front=vec3(.104,.345,.66)*jump*(.38+2.5*skinLine)*phase;
    front+=vec3(.049,.076,.119)*swept*(.041+.49*lace)*phase;
    // A bright fold is seen almost edge on. The upstream density
    // masks part of the inner material instead of illuminating every layer.
    float braid=fn(q*125.+flow(q*36.)*3.1+4.51*w,3,.52);
    float wire=gauss((knots+.39*fine+.19*braid-.112)*32.);
    float furrow=ramp(.24,.60,g.x)*ramp(.71,.18,g.y);
    float shockSkin=jump*(.58+2.74*wire+1.13*braid)*(.41+sub);
    float ruffle=gauss((g.z-.34+.113*knots+.04*braid)*38.)*window;
    front+=phase*(vec3(.086,.447,.963)*shockSkin+vec3(.85,.42,.14)*ruffle*(.48+2.29*wire));
    float thermal=phase*sat(.67*shocked+.33*sheet);
    source*=max(.07,1.+thermal*(.87*braid+.74*wire-.16));
    opacity+=.021*furrow*rho*(.69+1.8*wire)*phase;
    float light=(.73+.16*phase)*(.23+.77*ramp(-.9,.5,dot(nrm,normalize(vec3(-.65,.2,.5)))));
    c+=Tr*ds*light*(source*tint+front*.415+(.001+rim*.022)*shocked*vec3(.18,.48,.93));
    Tr*=exp(-ds*opacity);
 }
 float bloom=exp(-3.69*age);
 vec3 hot=mix(vec3(1.8,1.15,.7),vec3(.66,.80,1.25),ramp(.65,2.,age));
 c+=Tr*(bg+hot*(bloom*2.06+.004)*(.003/(.000032+r0*r0)+2.5*exp(-10.*r0)));
 // The core becomes visible first. A front that covers successive
 // angles of the lens replaces the former frame-wide exposure jump.
 float dt=filmTime-25.02;
 float open=E(-.342,.147,dt);
 float reach=.008+1.018*pow(open,1.131);
 vec3 D=normalize(vec3(p,.042));
 float slip=fn(D*3.42+.78*flow(D*2.13+dt),5,.65);
 float ring=length(p*vec2(.96,1.046))*(1.+.094*slip);
 float progress=ramp(reach*1.445+.005,reach*.435,ring);
 float rim=gauss((ring-reach)/(.011+.341*reach));
 float exposure=exp(-max(0.,dt)*10.25);
 float beam=exp(2.08*slip+.57*f3(D*28.11+.6*dt));
 vec3 diffuse=hot*.34*exposure;
 diffuse+=vec3(.59,.735,1.11)*(.093*beam+.53*rim*beam)*gauss((dt+.072)/.166);
 diffuse*=progress*open;
 c*=mix(progress,1.,E(-.044,.003,dt))*(.094+.906*open);
 c+=diffuse;
 float envelope=E(-.159,.028,dt)*(1.-E(.028,.212,dt));
 c+=vec3(.93,1.02,1.13)*.95*envelope*exp(-3.08*ring)*(.79+.21*beam);
 return c;
}
