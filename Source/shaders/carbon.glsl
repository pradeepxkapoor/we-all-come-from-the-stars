// Density lobes are a visual analogy. Three helium nuclei, a brief
// two-body state, then a third approach, without literal planetary orbits.
vec3 scene(vec2 xy){
 float u=sat((t-17.64)/4.88);
 float j=E(18.08,19.94,t);
 float k=E(19.41,21.05,t);
 float vanish=E(21.30,22.44,t);
 float v=t-18.;
 vec3 cam=vec3(0,0,2.8-.13*v-.93*vanish);
 vec3 rd=normalize(vec3(rot(.28*v-.8)*xy,-1.18));
 vec3 a=mix(vec3(-1.61,.60,-.05),vec3(-.15,.0,.08),j);
 vec3 b=mix(vec3(.78,-.46,.32),vec3(.15,.03,-.02),j);
 vec3 e=mix(vec3(1.48,1.62,-.57),vec3(-.02,.16,.0),k);
 a.xy+=vec2(.1,.20)*sin(j*PI);
 e.x-=.58*sin(k*PI);
 a*=1.-.35*k;b*=1.-.35*k;
 vec3 colour=vec3(.0);float tr=1.;
 float dd=.0083/max(quality,.35);
 float st=max(.01,cam.z-1.52)+dd*rng();
 float one=gauss((t-19.80)/.14),two=gauss((t-20.93)/.23);
 for(int i=0;i<1200;i++,st+=dd){
    if(st>cam.z+1.9||tr<.006)break;
    vec3 p=cam+st*rd;
    float d1=length(p-a),d2=length(p-b),d3=length(p-e);
    float mind=min(d1,min(d2,d3));
    float r=length(p);
    vec3 w=spin(p,.43*v+3.4*mind,normalize(vec3(1.,.3,.51)));
    vec3 v1=flow(w*3.7+vec3(t*.37,.0,.0));
    vec3 q=w+.107*v1;
    float f=fn(q*12.6+v*.32,4,.52);
    float foam=fn(q*37.+v1,3,.57);
    float u1=exp(-14.3*d1),u2=exp(-14.3*d2),u3=exp(-14.3*d3);
    float D=-log(max(.000000001,u1+u2+u3))/14.3;
    // Build the creases and cusps from the gradient of the same
    // three-centre field as the density. They travel with the lobes.
    vec3 axis=normalize((p-a)*(u1/max(.005,d1))+(p-b)*(u2/max(.005,d2))
                 +(p-e)*(u3/max(.005,d3))+vec3(.0000001));
    vec3 edgeUV=spin(axis,1.06*v+1.04*D,normalize(vec3(.27,1.,.61)));
    float curl=fn(4.3*edgeUV+1.56*v1+vec3(.31,-.074,.151)*v,4,.58);
    float ridge=fn(13.8*edgeUV+3.44*flow(4.58*edgeUV+v*.17)+2.44*D,4,.52);
    float edge=D-.197-.018*f-.026*v1.z-.056*k-.031*curl;
    float net=gauss((curl*.62+ridge+.23*foam-.19)*12.1);
    float membrane=gauss((edge-.033*ridge-.043*curl-.017*foam)*138.);
    float margin=gauss((edge-.112-.066*curl-.031*ridge)*43.);
    float s=gauss(edge*76.);
    float hot=exp(-abs(edge)*18.);
    float pupil=ramp(.009,-.08,edge);
    float wave=gauss((edge-.125-.037*f)*118.)+.31*gauss((edge-.14-.04*f)*50.);
    float fleck=exp(min(2.7,2.48*foam+1.78*f));
    float mist=(.0005+.094*gauss((f-.06)*12.))*exp(-r*.97);
    float well=gauss((edge-.05)*5.)*(.11+gauss(f*13.5));
    vec3 tint=mix(vec3(1.1,.22,.036),vec3(.99,.70,.37),ramp(-.13,.82,f+.34));
    tint=mix(tint,vec3(.44,.71,1.02),.5*ramp(.58,.11,r)*k);
    vec3 col=tint*(s*3.9+.13*hot+.36*wave+well*.67)*fleck;
    col+=vec3(.13,.09,.21)*mist*fleck+vec3(.035,.009,.008)*(.035+pupil*.69);
    col+=vec3(.19,.46,.91)*(.32*gauss((edge-.29+.1*f)*25.)*fleck)*k;
    float braid=(.07+2.93*net)*exp(clamp(1.62*ridge+1.68*f,-3.,2.73));
    vec3 electric=mix(vec3(.11,.37,1.12),vec3(.65,.92,1.37),ramp(-.1,.38,f));
    col+=tint*membrane*(4.4+13.*braid)+electric*(.43+2.*k)*margin*braid;
    col+=hot*mix(tint,electric,.69*k)*(.08+1.69*net)*fleck;
    float reaction=length(p)-.064*f-.026*foam;
    float overtone=gauss((reaction-.281-(t-19.81)*1.12)*39.)*gauss((t-19.89)/.41)
         +gauss((reaction-.304-(t-20.95)*1.74)*41.)*gauss((t-21.037)/.46);
    col+=overtone*electric*exp(2.57*f)*(.12+1.98*net);
    float absorb=.13+7.*pupil+hot*1.65+.25*well+membrane*1.29;
    colour+=dd*tr*col;
    tr*=exp(-dd*absorb);
 }
 float light=.42*one+1.23*two;
 colour+=vec3(.86,.77,.61)*light*exp(-length(xy)*6.4)*.46;
 vec3 rad=normalize(rd);
 vec3 field=vec3(rad.xy*2.8,.1*t);
 float ed=length(xy);
 float ambient=fn(field+flow(field*.98+.12*t)*1.1,6,.62);
 colour+=vec3(.09,.015,.005)*exp(ambient*4.)*ramp(.17,.81,ed)*.45;
 return colour*vec3(1.01,.88,.80);
}
