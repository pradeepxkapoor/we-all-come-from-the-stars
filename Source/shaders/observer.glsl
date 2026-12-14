// Intersect the Blender figure in world space. The backward tilt is
// sculpted into the head. The slight rib-cage lift uses the breath cue.
struct Node{vec4 lo;vec4 hi;};
struct Facet{vec4 a;vec4 b;vec4 c;vec4 u;vec4 v;vec4 w;};
layout(std430,binding=0) readonly buffer Hierarchy {Node tree[];};
layout(std430,binding=1) readonly buffer Pieces {Facet faces[];};
uniform int nBoxes;
bool observer(vec3 ro,vec3 rd,inout float dist,out vec3 col){
 vec3 inv=1./(rd+vec3(2.e-10));
 float air=.5+.5*sin(2.32*(t-75.23));
 vec3 o=ro;
 o.y-=.0022;
 o.x-=.004*air;
 o.y/=(1.+.0024*air);
 vec3 d=rd;d.y/=(1.+.0024*air);
 int boxId=0,id=-1;vec3 bary=vec3(0.);
 for(int i=0;i<1800&&boxId<nBoxes;i++){
    Node nd=tree[boxId];vec3 a=(nd.lo.xyz-o)/d,b=(nd.hi.xyz-o)/d;
    vec3 s=min(a,b),e=max(a,b);
    float nearS=max(.00001,max(max(s.x,s.y),s.z)),farS=min(dist,min(min(e.x,e.y),e.z));
    if(nearS>farS){boxId=nd.hi.w>0.?int(nd.hi.w):boxId+1;continue;}
    boxId++;
    if(nd.lo.w<0.)continue;
    int start=int(nd.lo.w),end=start-int(nd.hi.w);
    for(int j=start;j<end;j++){
       Facet c=faces[j];
       vec3 e1=c.b.xyz-c.a.xyz,e2=c.c.xyz-c.a.xyz;
       vec3 k=cross(d,e2);
       float det=dot(e1,k);if(abs(det)<1.e-12)continue;
       vec3 dt=o-c.a.xyz;
       float u=dot(dt,k)/det;
       if(u<.0||u>1.)continue;
       vec3 q=cross(dt,e1);
       float v=dot(d,q)/det;
       if(v<.0||u+v>1.)continue;
       float h=dot(e2,q)/det;
       if(h>0.&&h<dist){
          dist=h;id=j;bary=vec3(1.-u-v,u,v);
       }
    }
 }
 if(id<0)return false;
 Facet f=faces[id];
 vec3 N=normalize(f.u.xyz*bary.x+f.v.xyz*bary.y+f.w.xyz*bary.z);
 if(dot(N,d)>0.)N=-N;
 vec3 x=o+d*dist;
 int mat=int(f.a.w);
 vec3 sun=normalize(vec3(-.91,.28,-.86));
 vec3 fill=normalize(vec3(-.64,.76,-.23));
 float fres=pow(1.-sat(-dot(d,N)),2.4);
 float key=sat(dot(N,sun));
 float cool=sat(dot(N,fill));
 float detail=fn(x*68.,3,.57);
 float pattern=fn(x*158.,4,.57);
 vec3 dye=vec3(.019,.028,.049);
 if(mat==2)dye=vec3(.049,.032,.027);
 if(mat==3)dye=vec3(.301,.154,.101);
 if(mat==4)dye=vec3(.047,.028,.023);
 if(mat==5)dye*=.62;
 if(mat==6)dye=vec3(.15);
 float occ=.53+.47*ramp(.0,1.5,x.y);
 float night=1.-E(76.18,77.23,t);
 col=dye*(vec3(.027,.043,.074)*(.33+.34*N.y+.47*cool+night*.66)+vec3(.079,.078,.095)*key);
 col*=1.+.27*detail+.11*pattern;
 col+=vec3(.036,.061,.096)*fres*(.013+.88*cool*cool+.20*key)*(.62+.35*detail);
 col+=vec3(.15,.068,.031)*pow(key,3.)*(.10+.57*fres);
 col+=vec3(.0021,.0044,.0073)*pow(cool,3.);
 col*=occ*(.55+.46*night);
 if(mat==3){
    vec2 pix=vec2((x.x-.021)/.000437+632.,105.+(1.722-x.y)/.000437);
    vec2 uv=clamp(pix/vec2(1066.,600.),vec2(.008),vec2(.992));
    float lod=clamp(log2(max(5.2,19.2*dist)*1080./R.y),.3,5.9);
    vec3 source=textureLod(plate,uv,lod).rgb;
    vec3 rgb=pow(source,vec3(2.40));
    float light=1.05*ramp(.86,.11,uv.y+.27*(uv.x-.60));
    vec3 face=rgb*(vec3(.062,.125,.205)+vec3(.22,.315,.39)*light*light*1.35);
    face+=pow(rgb,vec3(2.))*vec3(.068,.053,.04)*light;
    face*=.9+.30*smoothstep(.35,.9,ramp(.44,.84,source.r));
    face*=1.-.85*ramp(.006,.068,source.b-source.r);
    vec3 under=textureLod(plate,uv,min(6.,lod+1.72)).rgb;
    face=skinLight(face,source-under,ramp(.82,.23,uv.x+uv.y*.158),.89);
    face+=vec3(.056,.037,.027)*ramp(.14,.57,source.r)*ramp(.34,.83,source.g)*ramp(.82,.23,uv.x+uv.y*.158)*light*light;
    float close=1.-E(76.46,77.825,t);
    col=mix(col*.28,face,.002+.998*close*close);
 }
 if(mat==5||mat==0||mat==6){
    float close=1.-E(76.50,77.44,t);
    float fold=fn(x*vec3(39.,146.,28.)+1.52*flow(x*21.),4,.53);
    float tuft=f3(x*817.+12.*flow(x*23.));
    float veil=gauss((fold+.22*tuft+.22*detail)*7.);
    float fabric=ramp(.12,.76,key+.43*cool)*(.15+.82*fres);
    col*=max(.22,.86+.45*fold+.27*tuft+.13*veil);
    col+=vec3(.018,.028,.048)*fabric*(.64+.44*tuft+.83*veil);
    col*=.69+.31*(1.-close);
 }
 return true;
}
