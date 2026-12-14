// A streak of light from a small incoming body, seen both above the coast
// and reflected in the sea. Coordinates live on a fixed tangent plane of
// the sky. The luminous train advects after passage while the grains fade.
vec3 visitor(vec3 d,float epoch){
  if(epoch<0. || epoch>2.53 || d.y<.04)return vec3(0);
  vec3 axis=vec3(-sin(.422),tan(.266),-cos(.422));
  vec3 z=transpose(aim(vec3(0),axis))*d;
  if(z.z<.36)return vec3(0);
  vec2 p=z.xy/z.z*.849+vec2(.186,0.);
  vec2 start=vec2(.751,.439), end=vec2(-.044,.004);
  vec2 path=end-start;
  vec2 w=normalize(vec2(-path.y,path.x));
  vec2 q=p-start;
  float s=dot(q,path)/dot(path,path);
  float h=dot(q,w);
  if(abs(h)>.077||s<-.09||s>1.13)return vec3(0.);
  float u=epoch/1.18;
  float head=1.18*u-.18*u*u;
  float rem=head-s;
  float after=max(0.,rem);
  float life=E(0.,.23,head)*(1.-E(.84,1.01,head));
  float split=gauss((head-.649)/.033);
  float bright=.75+.23*head+split*1.42+.35*gauss((head-.818)/.041);
  float dist=length(q-path*head);
  vec3 cyan=vec3(.46,.98,1.0), straw=vec3(1.,.61,.30);
  vec3 colour=mix(cyan,straw,ramp(.36,.99,s));
  float speck=3.80*gauss(dist/.00183)+.39*gauss(dist/.0057)+.042*gauss(dist/.019);
  vec3 ret=life*bright*speck*(colour+.44);
  float lines=E(.015,.30,s)*(1.-E(.83,1.034,s))*ramp(-.002,.002,rem);
  float crosswind=f3(vec3(s*16.,19.56,s*4.8))*.006*after;
  float wave=h+.006*after*after+crosswind;
  float core=gauss(wave/(.00059+.00122*after));
  float mist=gauss(wave/(.0028+.004*after));
  float halo=gauss(wave/(.008+.0032*after));
  float burn=.49+.91*gauss((s-.65)/.047)+.35*gauss((s-.81)/.064);
  float density=(1.+.18*f3(vec3(266.*s,24.*wave,.22)))*lines*burn;
  ret+=colour*density*(core*1.55+.108*mist+.011*halo)*exp(-after*11.6);
  ret+=vec3(.29,.69,1.)*density*(.055*core+.015*mist)*exp(-after*3.51);
  if(head>.567){
    for(int k=0;k<10;k++){
       vec3 v=hash33(vec3(k,13.2,3.51));
       float onset=.584+.162*v.x;
       float du=max(.0,head-onset);
       float a=du*(1.-.35*v.z)-.343*v.y*du*du;
       float drag=s-onset;
       float delta=drag-a;
       float dive=(v.y-.39)*.133*max(.0,drag)+.065*max(.0,drag)*max(.0,drag);
       float decay=E(.0,.036,du)*(1.-E(.072+.064*v.x,.27+.105*v.z,du));
       float tail=ramp(-.0015,.0,drag)*ramp(.00084,-.0005,delta)*exp(-abs(delta)*43.);
       float a2=length(vec2(delta,wave-dive));
       ret+=straw*(.51+.83*v.z)*decay*(.27*tail*gauss((wave-dive)/.00049)+
            .74*gauss(a2/.00098)+.068*gauss(a2/.0033));
    }
  }
  return ret*(1.-E(1.72,2.47,epoch));
}
