// The pupil in this photograph has centre (2582.5,2528.5) and radii
// (580,556). Everything, including the pupil reflex and the travelling
// caustic, is in the one circular material chart. No second aperture.
float pupilSize(){
 float f=filmTime;
 return .287+.079*E(70.16,72.19,f)-.099*E(72.52,73.56,f)
        +.0026*sin(4.1*f)+.0012*sin(7.2*f);
}
vec2 fibresUV(vec2 q){
 float h=pupilSize();
 float r=length(q);
 float rr=mix(.292*r/h,.292+(r-h)*.708/(1.-h),step(h,r));
 vec2 axis=q/max(.00001,r);
 return (vec2(2582.5,2528.5)+axis*rr*vec2(1986.,-1904.))/vec2(5225.,5154.);
}
vec3 pigmentAt(vec2 uv,float lod){
 return textureLod(plateB,clamp(uv,.001,.999),max(lod,0.)).rgb;
}
vec3 irisCloth(vec2 q,vec3 view,float light){
 float r=length(q);
 if(r>1.17)return vec3(.015,.022,.028);
 float f=filmTime,dil=pupilSize();
 vec2 axis=q/max(.00001,r);
 vec2 uv=fibresUV(q);
 float lod=max(0.,log2((pathA.x*1.18)/max(R.y,100.)));
 vec3 layer=pigmentAt(uv,lod);
 float height=luma(layer);
 vec2 slope=view.xy/max(.36,view.z);
 vec2 u=uv+vec2(-1.,1.)*slope*(height-.42)*.0025;
 vec3 st=pigmentAt(u,lod);
 vec3 sun=pigmentAt(u+vec2(-.00063,-.00087),lod+.36);
 vec3 valley=pigmentAt(uv+vec2(.00099,.00082),lod+.65);
 float rel=luma(st)-luma(valley);
 float sm=dot(sun-st,vec3(.28,.51,.21));
 vec3 grainCoords=vec3(89.*r,740.*atan(q.y,q.x),r*43.);
 vec3 meander=flow(grainCoords*vec3(.94,.48,.57));
 vec3 detail=grainCoords+meander*vec3(1.43,1.25,.95)+vec3(.0,3.27*rel,0.);
 float streaks=f3(detail);
 float highlights=fn(detail*vec3(1.95,2.94,1.32)+.73*flow(detail),4,.62);
 float thread=gauss((highlights-.15)*12.);
 float mid=gauss((streaks+.21*highlights-.065)*10.);
 float ripple=gauss((streaks-.08+.14*meander.y)*29.);
 float warp=fn(detail*vec3(2.81,4.13,3.3)+.73*flow(detail*3.48),4,.55);
 float sheen=gauss((warp-.21)*13.);
 float close=E(68.24,69.49,f)*(1.-E(70.47,71.96,f));
 float grain=f3(q.xyy*3700.);
 float lace=gauss((streaks-.19)*15.);
 vec3 col=pow(.73*st+.27*layer,vec3(2.26))*vec3(.345,.425,.545);
 float arc=.57+.50*sat(.63-.64*q.x+.55*q.y);
 float beam=gauss((q.x+.35*q.y-.91+.51*E(69.3,72.94,f))/.315);
 col*=vec3(.97,1.03,1.09)*arc*(.66+.32*beam+.28*height);
 col*=1.+.32*rel-.34*sm+(.27*streaks+.092*grain+.08*lace)*ramp(75.,650.,pathA.x);
 col*=.35+.69*ramp(1.012,.735,r);
 col*=1.+close*(.39*meander.z+.48*streaks+.39*highlights+.31*warp+.48*mid+.33*thread+.31*ripple-.28);
 col+=close*height*vec3(.072,.075,.092)*(.58*thread+.52*ripple+.67*sheen*mid);
 col+=close*vec3(.029,.017,.012)*gauss((r-.456+.05*meander.y)/.071)*sheen;
 col*=1.+.54*close*rel-.34*close*sm;
 col+=vec3(.058,.038,.016)*ramp(.45,.77,height)*gauss((r-.48)/.098);
 vec3 relief=irisDepth(col,uv,axis,r,dil,lod,slope);
 col=mix(col,relief,.62+.38*close);
 col*=ramp(dil-.0025,dil+.019,r);
 col=mix(vec3(.00085,.0012,.0016),col,ramp(dil-.0007,dil+.006,r));
 float impulse=gauss((r-.611+.37*E(68.74,70.85,f))/.059)*gauss((f-69.88)/.80);
 col+=vec3(.282,.128,.036)*impulse*height*height*(.57+.61*lace)*ramp(dil,.41,r);
 return max(col,vec3(.00048))*light;
}
vec3 cornealSky(vec2 q,vec3 view,vec3 norm,float starAmount){
 vec3 outRay=reflect(-view,norm);
 vec3 refl=outRay;
 refl.xy=rot(-.45)*refl.xy;
 refl.yz=rot(-.86)*refl.yz;
 refl.xz=rot(2.30)*refl.xz;
 vec3 tonal=sky(refl,4.7);
 float F=.022+.978*pow(1.-sat(dot(view,norm)),5.);
 vec3 coat=F*(.58*sky(refl,.47)+vec3(.35,.62,.94)*tonal
         +pow(sat(.72-.69*refl.y),2.)*vec3(.012,.081,.187));
 vec3 vista=normalize(vec3((q-vec2(.016,.051)+vec2(.043,.023)*view.xy)*.78,.592));
 vec3 stars=sky(vista,.23);
 vec3 arch=sky(vista,2.13);
 vec3 sub=max(vec3(0),sky(vista,.98)-arch);
 vec3 sheen=1.6*stars*vec3(.50,.81,1.15)+.92*max(vec3(0.),arch-.0031)*vec3(.82,1.07,1.29)+1.32*sub;
 float haze=.017*ramp(.46,.76,outRay.y)*ramp(.97,.73,outRay.y);
 vec3 water=reflectedCoast(outRay,dot(view,norm),-.013);
 return (coat+.69*water+sheen*starAmount+vec3(.48,.69,.99)*haze)*ramp(1.03,.71,length(q));
}
vec3 catchLight(vec2 q,vec2 point,float size){
 float a=length(q-point)/size;
 return vec3(.67,.87,1.)*(1.64*gauss(a)+.068*gauss(.226*a)+.011*gauss(.079*a));
}
vec3 irisAt(vec2 q,vec3 view,float light){
 float r=length(q);
 vec3 N=normalize(vec3(q,sqrt(max(.02,2.24-r*r))));
 vec3 col=irisCloth(q,view,light);
 float f=filmTime,k=E(70.09,71.92,f);
 vec2 highlight=vec2(-.207,.186)+view.xy*.43;
 col+=k*(cornealSky(q,view,N,.57+.72*E(70.79,72.66,f))+catchLight(q,highlight,.0165));
 return col;
}
vec3 actualIris(Frame ray){
 vec2 q=(ray.o.xy-ray.d.xy*ray.o.z/ray.d.z)/1450.;
 return irisAt(q,-ray.d,1.);
}
