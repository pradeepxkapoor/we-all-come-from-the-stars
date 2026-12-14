// Erythrocyte profile after Evans & Fung (1972), in cell radii.
// The near membrane and the vessel are lit through participating fluid.
struct Body{vec4 centre;vec4 u;vec4 v;vec4 w;};
layout(std430,binding=2) readonly buffer Corpuscles {Body red[];};
uniform int nCells;
float clockB;
vec2 vesselAxis(float z){
 return vec2(.58*(cos(z*.24)-1.),.43*sin(z*.31));
}
float vessel(vec3 p){
 vec2 q=p.xy-vesselAxis(p.z);
 float theta=atan(q.y,q.x);
 vec3 u=vec3(q,(p.z+.94*clockB)*.37);
 float layer=.081*f3(u*2.4+1.1*flow(u))+.026*f3(u*11.);
 return 4.49+.12*sin(theta*7.+.45*p.z)+layer-length(q);
}
vec3 wallNormal(vec3 p){
 vec2 e=vec2(.009,0);
 return normalize(vec3(vessel(p+e.xyy)-vessel(p-e.xyy),vessel(p+e.yxy)-vessel(p-e.yxy),vessel(p+e.yyx)-vessel(p-e.yyx)));
}
float disc(vec3 x,float a,float phase){
 float s=dot(x.xy,x.xy);
 // Membrane flexes more strongly where the shear rate is high.
 x.z+=a*((x.x*x.x-.33)*sin(phase)+.43*sin(phase*1.2+3.1*x.y)*x.y);
 // Tangential displacement pinches the leading edge of the cell during shear.
 float flex=x.x*x.y*(x.x*x.x-x.y*x.y);
 x.z+=a*(.34*flex*cos(phase*.76)+.043*sin(9.*x.x+2.6*x.y+phase)*s);
 float r2=clamp(s,0.,1.);
 float h=(.81+7.83*r2-4.39*r2*r2)/7.82;
 // Zero set is z = +/- h sqrt(1-r^2)
 float A=x.z/h;
 float f=sqrt(s+A*A)-1.;
 return f*mix(.69*h,min(.64,.96*h),ramp(.25,.8,s));
}
vec3 normDisc(vec3 p,float a,float b){
 vec2 e=vec2(.002,0);
 return normalize(vec3(disc(p+e.xyy,a,b)-disc(p-e.xyy,a,b),disc(p+e.yxy,a,b)-disc(p-e.yxy,a,b),disc(p+e.yyx,a,b)-disc(p-e.yyx,a,b)));
}
#include "path"
vec3 corpuscles(vec3 cam,vec3 rd,float entry){
 clockB=t-61.55;
 float pulse=.52*sin(beatPhase)+.28*sin(2.*beatPhase);
 float closest=29.+entry;
 int id=-1;
 vec3 hp;vec3 localP;vec3 N;float a,phaseCell;
 for(int j=0;j<nCells;j++){
    Body v=red[j];
    vec3 pos=v.centre.xyz;
    pos.xy+=vesselAxis(pos.z);
    float r=v.centre.w;
    vec2 sph=sphere(cam-pos,rd,r*1.035);
    if(sph.x>closest||sph.y<.003)continue;
    mat3 T=mat3(v.u.xyz,v.v.xyz,v.w.xyz);
    vec3 o=((cam-pos)*T)/r;
    vec3 d=rd*T;
    float b=t*1.07+v.u.w*87.+.29*pulse;
    float shear=(.060+.183*v.v.w)*(.99+.13*pulse);
    float u=max(.001,sph.x)/r;
    float limit=min(sph.y,closest)/r;
    if(disc(o+u*d,shear,b)<-.001) continue;
    for(int i=0;i<62&&u<limit;i++){
       vec3 q=o+u*d;
       float L=disc(q,shear,b);
       if(L<=.00066){
          id=j;a=shear;phaseCell=b;localP=q;
          closest=u*r;
          break;
       }
       u+=L*.89;
    }
 }
 // Start the back wall search on the far side of the entry surface.
 // This keeps the nearest red cell in focus as the camera passes outward.
 float mid=-dot(cam.xy,rd.xy)/max(.0001,dot(rd.xy,rd.xy));
 float wall=max(.02,max(entry,clamp(.89*mid,0.,66.)));
 bool inside=false;
 for(int i=0;i<95&&wall<closest;i++){
    float phi=vessel(cam+wall*rd);
    if(phi<.0017){id=-2;closest=wall;inside=true;break;}
    wall+=phi*.66;
 }
 hp=cam+closest*rd;
 vec3 key=normalize(vec3(-.87,.81,.77));
 vec3 fromBack=normalize(vec3(.62,.28,-.76));
 float light=1.+.108*pulse;
 vec3 mist=vec3(.183,.012,.006)*(.74+.32*rd.y+.45*rd.x);
 mist+=vec3(.42,.179,.038)*pow(sat(dot(rd,fromBack)),9.);
 vec3 col=mist;
 if(id>=0){
    Body v=red[id];
    mat3 T=mat3(v.u.xyz,v.v.xyz,v.w.xyz);
    vec3 q=localP;vec3 n0=normDisc(q,a,phaseCell);
    vec3 w=q+vec3(.3,.0,.1)*v.u.w;
    vec3 blot=flow(w*6.45+.32*clockB);
    float noise=fn(w*16.+.8*blot,4,.53);
    vec3 fine=flow(w*167.+blot*3.);
    N=normalize(T*(n0+.035*blot+.025*flow(w*49.+blot)+.022*fine));
    float cosView=sat(dot(-rd,N));
    float rad=length(q.xy);
    float deep=gauss(rad/.427);
    float wrap=sat((dot(key,N)+.37)*.72);
    float fresnel=pow(1.-cosView,2.45);
    float peak=pow(sat(dot(key,reflect(rd,N))),max(29.,93.+14.*blot.x+48.*noise));
    float spec=pow(sat(dot(key,reflect(rd,N))),15.);
    float broad=sat(.5+.52*dot(N,fromBack));
    float nside=1.-.16*sat(dot(N,rd));
    float lam=dot(N,key);
    float shade=.84+.16*N.y;
    // Shadow projected along a sampled ray to a finite source. A flattened
    // ellipsoid estimates optical path length through nearby erythrocytes.
    float od=0.;
    vec3 ls=normalize(key+.50*(aim(key,vec3(0))*vec3(aperture(),0.)));
    for(int j=0;j<nCells;j++){
       if(j==id)continue;
       vec3 centre=red[j].centre.xyz;
       centre.xy+=vesselAxis(centre.z);
       vec3 ray=hp-centre;
       float along=-dot(ray,ls);
       float r=red[j].centre.w;
       if(along<-.5||along>6.||dot(ray,ray)-along*along>r*r)continue;
       vec3 normal=red[j].w.xyz;
       vec3 so=ray+normal*dot(normal,ray)*2.;
       vec3 sd=ls+normal*dot(normal,ls)*2.;
       float inv=1./length(sd);
       vec2 bounds=sphere(so,sd*inv,r)*inv;
       od+=max(0.,bounds.y-max(0.,bounds.x))*ramp(6.,2.,along);
    }
    vec3 scatter=exp(-od*vec3(1.26,3.2,4.16));
    float specLight=.08+.92*scatter.y;
    vec3 graze=normalize(vec3(-.74,.6,-.15));
    float chill=pow(sat(dot(reflect(rd,N),graze)),48.);
    float twirl=fn(w*59.+1.72*blot+fine*.52,3,.65);
    float flecks=gauss((twirl-.36)*9.7)*gauss((noise+.07)*8.4);
    float r2=clamp(rad*rad,0.,1.);
    float thick=2.*(.81+7.83*r2-4.39*r2*r2)/7.82*sqrt(1.-r2);
    // Integrate the chord through a sheared biconcave body, including
    // the far rim on oblique paths. Each interval straddles the membrane.
    vec3 into=refract(rd,faceforward(N,rd,N),.962)*T;
    vec3 toward=-fromBack*T;
    float chord=0., sunPath=0.;
    for(int k=0;k<16;k++){
       float u=(float(k)+.5)*.0625;
       float stride=.032+3.95*u;
       float stepL=u*(.032+1.975*u);
       chord+=ramp(.023*stride,-.023*stride,disc(q+stepL*into,a,phaseCell))*(stride/16.);
       sunPath+=ramp(.023*stride,-.023*stride,disc(q-stepL*toward,a,phaseCell))*(stride/16.);
    }
    chord=mix(min(1.7,thick/max(.39,cosView)),chord,.84);
    vec3 trans=exp(-vec3(2.41,8.79,13.4)*max(.012,chord));
    vec3 lightEntry=exp(-vec3(2.95,6.28,10.2)*sunPath);
    float shell=gauss((rad-.831)*8.1);
    float relief=gauss((twirl+.065+.32*noise)*21.)*ramp(.14,.47,noise+.39*blot.y);
    vec3 redMat=mix(vec3(.223,.0034,.0021),vec3(.46,.016,.006),v.u.w);
    redMat*=.89+.24*noise+.17*blot.x+.12*fine.y+.16*twirl;
    col=redMat*(.121+1.23*wrap*wrap+.92*broad*broad+.089*noise);
    col*=.91+.12*relief+.12*lightEntry.r-.16*shell*(1.-lightEntry.r);
    col+=trans*vec3(.32,.093,.062)*(.14+.76*sat(.21-dot(N,fromBack)));
    col+=vec3(.237,.049,.023)*lightEntry*(.028+.63*shell+.11*deep)*(.32+.53*broad);
    col*=1.-.711*deep;
    col*=vec3(.285,.27,.39)+vec3(.81,.76,.87)*scatter;
    col+=vec3(1.,.46,.27)*specLight*(.155*spec+.30*peak+.051*flecks*wrap);
    col+=vec3(.42,.40,.39)*(.28+.72*scatter.y)*chill*.54;
    col+=vec3(.21,.024,.019)*gauss((rad-.645)*6.1)*(.37-.29*N.x+.44*N.y)*(.55+.81*noise+.24*fine.y);
    col+=vec3(.89,.39,.24)*(.092*spec+.26*peak)*(.77+.48*noise)*specLight;
    col+=vec3(1.,.42,.168)*fresnel*(.029+.21*wrap+.55*broad*broad)*(.39+.61*scatter.r);
    col+=vec3(.15,.025,.008)*gauss((cosView-.19)*12.)*broad;
    col*=shade*(1.-.39*v.v.w)*nside;
    col*=mix(vec3(.76,.82,.91),vec3(1.12,1.01,.91),ramp(-.43,.72,dot(N,key)+.19*noise));
 }else if(inside){
    vec3 h=hp;h.z+=.94*clockB;
    vec3 w=flow(h*.89);
    float soft=fn(h*vec3(2.,2.,1.)+w,6,.57);
    float fibers=fn(h*vec3(16.,16.,5.)+w*1.66,4,.53);
    N=normalize(wallNormal(hp)+.18*w+.17*flow(h*23.));
    float fres=1.-sat(dot(-rd,N));
    float wet=pow(sat(dot(key,reflect(rd,N))),56.);
    float stria=gauss((soft-.08+.23*fibers)*10.);
    col=mix(vec3(.017,.00066,.0008),vec3(.197,.012,.006),sat(.31+.78*soft+.29*fibers));
    col+=vec3(.103,.007,.002)*stria;
    col*=.36+.86*sat(dot(N,key)+.41);
    // Endothelial lining, stretched along the direction of flow. The
    // surface ripples follow the same travel as the inner wall.
    vec2 rr=h.xy-vesselAxis(hp.z);
    float az=atan(rr.y,rr.x);
    vec3 chart=vec3(h.z*.67,rr*1.71)+.25*w+.049*flow(h*3.6);
    float seam=gauss((f3(chart)+.052*fibers)*24.);
    float rib=gauss((fn(chart*vec3(.44,4.12,4.12)+w,4,.49)-.16)*15.);
    float lining=sat(.5+.62*sin(19.*az+.12*h.z+.47*soft));
    col*=.67+.42*lining+.53*seam+.29*soft;
    col+=vec3(.115,.013,.009)*(.22+lining)*(.46*rib+seam*.66)*sat(.65+dot(N,key));
    col+=vec3(.87,.26,.11)*(.31*wet+.088*fres*fres)*(1.-.58*seam);
 }
 float dep=1.-exp(-.13*max(0.,closest-max(0.,entry-.67)-1.16));
 col=mix(col,mist,.84*dep*dep+.041*dep);col*=vec3(.96,.96,1.23);
 vec3 v0=(cam+rd*min(5.,closest))*vec3(1.14,1.14,.56);
 col*=light*(.89+.26*f3(v0+vec3(0,0,.3*clockB))+.1*rd.y);
 return col;
}

#ifdef IN_VESSEL
vec3 scene(vec2 p){
 Frame a=trajectory(p);
 return corpuscles(a.o,a.d,0.);
}
#endif
