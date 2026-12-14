// A corona and stratified chromosphere over a sphere. Photospheric granules
// use a distorted cellular field. AIA detail modulates surface emissivity.
float grainCell(vec3 p){
 vec3 a=floor(p),f=fract(p);
 float m=3.,m2=3.;
 for(int i=-1;i<=1;i++)for(int j=-1;j<=1;j++)for(int k=-1;k<=1;k++){
    vec3 o=vec3(i,j,k);
    vec3 v=o+.15+.7*hash33(o+a)-f;
    float l=dot(v,v);
    m2=min(m2,max(m,l));m=min(m,l);
 }
 return sqrt(m2)-sqrt(m);
}
vec3 ground(vec3 p,vec3 rd,float a,float lod,float approach){
 vec3 norm=normalize(p);
 vec3 u=norm;
 // Track the photosphere as the field of view contracts. Uniform angular
 // motion would smear the granules by a large fraction of the film gate.
 float delay=max(.0,a-2.34);
 float track=min(a,2.34)+delay/(1.+1.84*delay);
 u.xz=rot(-.27+.20*track)*u.xz;
 u.xy=rot(-.44+.05*track)*u.xy;
 vec3 q=flow(u*6.+vec3(.29*t,.0,.01));
 vec3 w=flow(43.*u+1.8*q+vec3(.0,.0,.21*t));
 vec3 h=flow(10.*u+q+vec3(0.,0.,.2*t));
 vec3 advect=u+.019*q+.007*w+.002*flow(u*136.+h);
 float ch=triplanar(plateB,.5+.302*advect,u,lod).r;
 float mag=triplanar(plate,.5+.292*advect,u,lod).r;
 float fac=triplanar(plateC,.5+.274*advect,u,lod).r;
 float large=fn(advect*21.,6,.51);
 float cells=grainCell(250.*(advect+.0016*flow(820.*advect+.49*t)));
 float grn=smoothstep(.0,.23,cells);
 float scale=ramp(3.84,5.83,a);
 float granular=grainCell(793.*(advect+.00059*flow(542.*advect+.48*t)));
 grn*=1.-.65*scale*(1.-smoothstep(.0,.24,granular));
 float spots=ramp(.28,-.04,fac+.33*large);
 float turbulence=fn(advect*619.+1.5*w+vec3(0.,t*.55,.74),4,.6);
 float incl=sat(-dot(rd,norm));
 float heat= .04+.82*ch+.64*mag+.32*large+.26*fac+.23*turbulence;
 float exposure=(.42+.57*sqrt(incl))*(.12+1.07*grn)*(.15+.85*exp(-1.92*spots));
 exposure*=exp(turbulence*.89+.24*large)*(.53+.47*ramp(.09,.86,heat));
 vec3 fire=mix(vec3(.42,.025,.0015),vec3(1.4,.343,.026),ramp(.49,1.09,heat));
 fire=mix(fire,vec3(2.7,1.55,.65),ramp(.88,1.42,heat));
 fire+=vec3(1.8,2.2,2.8)*ramp(1.28,1.8,heat);
 // Dark penumbral fibrils follow the local active regions. The
 // intergranular lanes catch hotter footpoints at the magnetic network.
 vec3 b=u*39.+4.65*h+.66*w;
 float pore=f3(2.71*b+flow(1.4*b));
 float network=gauss((fac+.19*large-.277+.034*pore)*24.);
 float fibril=fn(174.*advect+8.1*flow(29.*u+2.0*q)+1.5*w,4,.51);
 float ledge=ramp(.13,.68,spots+.58*pore);
 float bright=pow(sat(.43+.8*fibril),3.)*network;
 exposure*=max(.12,1.-ledge*(.36+.47*fibril)+.36*bright+.13*pore);
 vec3 outLight=exposure*fire*mix(.54,.328,approach);
 outLight+=vec3(1.8,.67,.24)*bright*sq(1.-incl)*(.28+.47*grn);
 return outLight;
}
float arches(vec3 p,float h,float a){
    // Polar cross sections form families of arches anchored at two feet.
    vec3 e=p;
    e.xy=rot(.24)*e.xy;
    e.yz=rot(.305+.051*a)*e.yz;
    vec2 foot=e.xy-vec2(-.068,.083);
    vec3 seed=vec3(foot.x,h,foot.y);
    float ang=atan(max(.0,h),foot.x);
    vec3 bend=flow(seed*23.+vec3(.45*t,.2*t,13.));
    float rad=length(seed.xy+vec2(1.,-.64)*seed.z*.41+.018*bend.xy);
    float curl=seed.z+.108*seed.x+.037*sin(ang*1.71+.55*t)+.025*bend.z;
    vec3 pol=vec3(rad*68.,curl*101.,ang*.74+4.);
    float ribbons=f3(pol+.46*bend+.070*t);
    float braid=fn(pol*vec3(5.1,4.6,3.2)+vec3(.0,.0,-.85*t)+.43*bend,3,.62);
    float peak=gauss((rad-.113-.016*sin(.63*t))/.024);
    float surround=gauss((rad-.16)/.071);
    float density=(peak+surround*.23)*gauss(curl/.033)*exp(min(4.6,9.7*ribbons+2.6*braid));
    density*=.012+.36*ramp(-.30,.41,braid)*exp(1.6*bend.y);
    density+=gauss((rad-.086-.038*bend.y)/.028)*gauss((seed.z-.055)/.028)*.31*exp(4.*braid);
    density+=gauss((rad-.215)/.038)*gauss((curl+.062)/.028)*.28*exp(4.*braid);
    // Material drains back along a twisting bundle. Paths have
    // independent footpoint position, length, pitch and drainage time.
    if(e.z>.0&&abs(seed.x)<.378&&abs(seed.z)<.223){
       float river=.0;
       float bendPhase=ang*3.4-.68*t;
       for(int i=0;i<3;i++){
          float k=float(i);
          float s=(k-1.)*.046;
          vec2 section=vec2(rad-.154-s-.017*sin(bendPhase+7.1*k),
                         curl+s*.72-.016*cos(bendPhase*1.41+3.79*k));
          float lane=exp(-dot(section,section)*1630.);
          if(lane<.001)continue;
          float phase=ang*2.71+(.53+.085*k)*t+7.68*k;
          vec2 twisted=rot(-1.13*bendPhase+2.89*k)*section;
          vec3 strand=vec3(twisted*vec2(135.,581.)+k*54.,ang*1.8-.29*t);
          float strandVal=fn(strand+1.36*bend,3,.57);
          float thin=gauss((strandVal-.137)*16.1);
          float clump=exp(min(2.82,4.01*f3(vec3(section*53.,phase))));
          river+=lane*(.17+.57*thin)*clump*exp(2.81*strandVal);
       }
       density+=river*1.17;
    }
    return density*step(0.,e.z)*ramp(.0,.009,h);
}
vec3 scene(vec2 xy){
 float a=sat((t-8.0)/6.53);
 float approach=E(8.4,14.88,t);
 float d=1.+exp(mix(log(3.9),log(.011),pow(a,1.34)));
 // Interpolate angular scale in log space across the gas and
 // photosphere. Keep moving after the last illuminated shell clears.
 float envelope=pow(max(.0,1.-E(7.32,9.17,t)),2.04);
 d*=exp(log(1.+17.86/d)*envelope);
 vec3 cam=vec3(0,0,d);
 d=1.+sqrt(sq(d-1.)+sq(.034));
 float slant=.12+.33*approach;
 xy=rot(-slant)*xy;
 vec3 rd=normalize(vec3(xy,.84-.11*approach));rd.z=-rd.z;
 float pitch=asin(1./d)*(.08+.91*E(8.33,12.2,t))-1.03*E(12.76,15.44,t);
 rd.yz=rot(pitch)*rd.yz;
 rd.xz=rot(-.025*sin(t*1.2))*rd.xz;
 vec2 inter=sphere(cam,rd,1.);
 vec2 outer=sphere(cam,rd,1.43);
 vec3 bg=sky(rd,1.8)*.035;
 float dist=max(outer.x,.0);
 // Only an intersection in front of the camera occludes the atmosphere.
 float face=inter.x>.0?min(outer.y,inter.x):outer.y;
 float stepLen=clamp((face-dist)/(139.*max(.3,quality)),.0006,.009);
 dist+=rng()*stepLen;
 float near=rd.z>.0?length(cam):length(cross(rd,cam));
 float opacity=1.;
 vec3 L=vec3(.0);
 float phase=t-8.;
 for(int i=0;i<445;i++){
    if(dist>=face||opacity<.002)break;
    vec3 p=cam+rd*dist;
    float r=length(p);float h=r-1.;
    vec3 norm=p/r;
    float speed=pow(max(0.,h),.49);
    vec3 v=norm*13.;
    v.z+=.25*phase;
    vec3 flowdir=flow(v-2.*speed);
    float strength=exp(3.1*f3(v*.69+.38*flowdir));
    float haze=exp(-22.*h)*.038;
    float strands=fn(105.*norm+flowdir*3.-speed*4.+vec3(.0,0.,-t*.70),4,.6);
    float plumes=exp(-h*56.+5.48*strands);
    float mag=arches(p,h,a);
    float rise=strength*(.14*haze+1.87*plumes);
    vec3 tint=vec3(1.15,.167,.012);
    float chrom=exp(-410.*h)*(.18+.22*strength)*exp(strands*1.7);
    float intensity=rise+chrom*37.;
    if(h<.105){
       vec3 root=norm*312.+3.45*flow(44.*norm+t*.113)+speed*vec3(7.,-19.,6.);
       float spike=fn(root+flow(root*.27),3,.55);
       float plume=gauss((strands+.20*spike-.196)*9.5)*exp(-84.*h);
       float fire=.104*strength*exp(min(3.67,6.72*spike))*exp(-64.*h)+plume*strength;
       L+=opacity*stepLen*fire*vec3(2.1,.51,.043);
       opacity*=exp(-stepLen*fire*.86);
    }
    L+=opacity*stepLen*(intensity*tint+mag*(vec3(1.,.138,.008)*5.28+vec3(.27,.22,.089)*mag*.141));
    opacity*=exp(-stepLen*(intensity*.41+mag*3.));
    dist+=stepLen;
 }
 if(inter.x<1e3 && inter.x>0.){
    vec3 pos=cam+inter.x*rd;
    float lod=max(0.,log2(1480.*inter.x/(R.y*.89))-.5);
    bg=ground(pos,rd,phase,lod,approach);
 }else bg+=vec3(.92,.14,.034)*exp(-8.5*(max(near,1.)-1.))*.042;
 float flash=exp(-max(.0,t-8.25)*3.88);
 vec3 colour=bg*opacity+L;
 float radius=length(xy);
 vec3 flare=normalize(vec3(xy,.081*exp(.77*(min(t,9.91)-8.19))));
 float g=f5(flare*3.2+.71*flow(flare*2.81)+.38*t);
 float rays=exp(1.68*g)*(1.+.35*f3(flare*57.+.41*t));
 float angle=radius-.021*g;
 float edge=E(7.39,8.74,t);
 float blue=gauss((angle-.533*edge)/(.036+.123*edge));
 vec3 scattered=vec3(.21,.43,.82)*(.072+.27*blue)*rays;
 scattered+=vec3(.37,.69,1.)*exp(-3.46*radius)*.136;
 scattered+=vec3(1.31,.75,.372)*.338*exp(-11.79*radius);
 colour+=scattered*flash;
 return colour;
}
