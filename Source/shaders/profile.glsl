// At macro scale the iris is continuous with the vascular camera. At
// oblique angles the two lids move independently, in the coordinates of
// one portrait. No second set of periorbital landmarks enters the shot.
#include "path"
#include "iris"
#include "projection"
const float limbus=77.;
float spline(float a,float b,float da,float db,float x){
 return a+(da+x*(3.*(b-a)-2.*da-db+x*(da+db+2.*(a-b))))*x;
}
// Curves measured along the palpebral margins in the profile photograph.
vec2 margins(float h){
 float x=clamp(h,-42.,112.);
 float top=x<-20.?spline(2.8,9.1,.9,10.3,(x+42.)/22.):
           x<15.?spline(9.1,21.3,16.4,9.7,(x+20.)/35.):
           x<47.?spline(21.3,27.4,8.8,.3,(x-15.)/32.):
           x<67.?spline(27.4,21.1,.18,-15.,(x-47.)/20.):
           x<88.?spline(21.1,-7.,-15.7,-38.,(x-67.)/21.):
                  spline(-7.,-60.,-43.4,-57.,(x-88.)/24.);
 float bottom=x<0.?spline(2.8,-10.,-3.8,-16.,(x+42.)/42.):
               x<70.?spline(-10.,-39.,-26.6,-36.,x/70.):
                    spline(-39.,-60.,-21.6,-33.,(x-70.)/42.);
 return vec2(top,bottom);
}
vec3 lightPortrait(vec2 p,vec2 uv,vec3 src){
 float u=E(73.195,76.60,t);
 float g=sat((t-73.20)/3.32);
 float top=step(.0,uv.y)*step(.0,uv.x);
 float blue=src.b-src.r;
 float a=1.-ramp(-.028,.040,blue)*ramp(.28,.68,src.b);
 a=max(a,1.-ramp(.25,.6,src.g));
 float minY=.108+.020*ramp(.1,.45,uv.x);
 a*=top*ramp(minY,minY+.035,uv.y);
 a*=max(ramp(.0,.13,uv.x-.16),ramp(.58,.76,uv.y)*ramp(.080,.135,uv.x));
 a*=1.-(1.-ramp(.29,.36,uv.x))*(1.-ramp(.49,.68,uv.y));
 a*=1.-ramp(.91,.99,uv.x)*(1.-ramp(.32,.46,uv.y));
 a*=1.-ramp(.36,.62,src.b)*ramp(.008,.049,blue);
 vec3 rgb=pow(src,vec3(2.40));
 float rim=ramp(.44,.84,src.r);
 float key=ramp(.86,.11,uv.y+.27*(uv.x-.60))*(.83+.22*u);
 vec3 lit=rgb*(vec3(.062,.125,.205)+vec3(.22,.315,.39)*key*key*1.35);
 lit+=pow(rgb,vec3(2.))*vec3(.068,.053,.04)*key;
 lit*=.9+.30*smoothstep(.35,.9,rim);
 vec3 under=textureLod(plate,clamp(uv,.002,.998),3.93).rgb;
 float side=ramp(.82,.23,uv.x+uv.y*.158);
 lit=skinLight(lit,src-under,side,.91);
 float fringe=ramp(.14,.57,src.r)*ramp(.34,.83,src.g);
 lit+=vec3(.065,.046,.03)*fringe*side*key*key;
 vec3 bg=duskPortrait(p);
 vec3 c=mix(bg,lit,a);
 return c;
}
// The tips of the visible lower cilia project into the lens. Each one
// grows from a registered point on the marginal curve rather than from
// the iris. Lift and nodal parallax are evaluated on every shutter ray.
const vec2 roots[18]=vec2[18](
 vec2(-30.6,8.1),vec2(-26.1,12.),vec2(-24.7,9.5),vec2(-19.1,16.4),
 vec2(-14.5,20.8),vec2(-7.8,13.5),vec2(3.4,23.),vec2(17.9,31.2),
 vec2(19.4,24.5),vec2(28.7,21.),vec2(41.8,30.2),vec2(49.1,27.5),
 vec2(55.8,33.9),vec2(62.7,21.7),vec2(67.8,29.4),vec2(77.9,24.6),
 vec2(84.1,27.1),vec2(87.8,29.8));
vec2 projectLashes(vec2 pixel,float lift,vec2 pupil){
 float occ=0.,shade=0.;
 for(int j=0;j<18;j++){
   vec2 root=roots[j];
   vec3 seed=hash33(vec3(float(j),42.,1.2));
   float h=root.x;
   float norm=mix(.385,1.,lift);
   float x=(h-25.2*(1.-lift))/norm;
   if(abs(x-pixel.x)>39.)continue;
   float y=margins(h).y-56.*(1.-lift)*pow(max(.0,1.-sq((h-33.)/75.)),.69);
   float height=root.y*(.51+.49*lift);
   float up=(pixel.y-y)/height;
   if(up<-.25||up>1.15)continue;
   float u=clamp(up,-.15,1.);
   float spread=(seed.z-.5)*.62-.23+.21*sin(.131*h);
   float curl=(.27+.63*seed.y)*(.48+.52*lift);
   float reach=height*(u*spread+curl*u*(1.-u));
   float dx=(pixel.x-x-reach)*inversesqrt(1.+sq(spread+curl*(1.-2.*u)));
   float w=(.57+.67*seed.x)*(.98-.64*u-.18*u*u);
   float dy=height*(up-u);
   float d=length(vec2(dx,dy)+pupil*(.63+.91*seed.y+.44*u));
   float hair=ramp(w+.58,w-.3,d)*ramp(-.19,.04,up)*ramp(1.02,.79,up);
   occ=max(occ,hair*(.63+.36*seed.x));
   shade=max(shade,.32*gauss((dx-2.3)/(2.65+1.34*u))*ramp(1.,.17,up)*ramp(-.23,.18,up));
 }
 return vec2(occ,shade);
}
vec3 scene(vec2 p){
 float f=filmTime;
 Frame ray=toStroma(trajectory(p));
 if(f<=73.135)return actualIris(ray);
 float turn=E(73.18,75.85,f);
 float lift=E(73.32,75.61,f);
 float settle=E(73.45,75.71,f);
 float pitch=1.154*turn;
 float zoom=portraitZoom();
 float roll=portraitRoll();
 float span=pathA.x/(1450.*pathB.w);
 float H=mix(limbus*span,5625.*zoom,E(73.29,75.75,f));
 float bank=mix(pathA.w,roll,E(73.21,75.56,f));
 vec2 plane=rot(bank)*p*H;
 vec2 uv=headChart(plane,zoom);
 vec2 pix=(uv-anchor)/chart;
 vec2 pupil=aperture();
 float edgeDist=length((uv-anchor)*vec2(1.77,1.));
 float dof=(1.-ramp(.067,.61,zoom))*.00097*ramp(.006,.067,edgeDist)+.000057;
 float macro=1.-E(75.28,76.73,f);
 float x=mix(pix.x*.385+25.2,pix.x,lift);
 vec2 rim=margins(x);
 float dilation=max(.0,1.-sq((x-33.)/75.));
 vec2 raised=vec2(66.,-56.)*pow(dilation,.69)*(1.-lift);
 vec2 gate=rim+raised;
 float sill=ramp(-39.,-20.,x)*ramp(105.,85.,x);
 float ripple=(.72*f3(vec3(.14*x,4.6,2.7))+.34*f3(vec3(.58*x,1.4,.36)))*sill;
 gate+=vec2(ripple,-.72*ripple);
 float blink=E(73.93,75.40,f);
 vec2 gap=vec2(gate.x-pix.y,pix.y-gate.y);
 float dist=min(gap.x,gap.y);
 // Each margin is an occluding surface. Sample its original pores and
 // lashes in its own local chart and keep the wet edge in the same plane.
 float U=ramp(-3.7,3.7,gap.y-gap.x);
 vec2 skin=vec2(x,pix.y-mix(raised.y,raised.x,U));
 vec2 duv=anchor+skin*chart;
 duv+=dof*pupil*(1.+.43*macro);
 float level=max(0.,log2(H/R.y));
 vec3 src=textureLod(plate,clamp(duv,.00001,.99999),level).rgb;
 vec3 finer=textureLod(plate,clamp(duv,.0001,.9999),1.52).rgb;
 src=max(vec3(.0),src+.40*macro*(src-finer));
 vec3 face=lightPortrait(p,duv,src);
 if(f>=78.32||abs(pix.x)>360.||abs(pix.y)>215.)return face;
 if(macro>.0){
   vec3 pore=vec3((duv-anchor)/chart*2.21,1.35);
   float bump=f3(pore)+.43*fn(pore*2.72,3,.57);
   vec2 micro=skin*4.55+pupil*(.84+.062*abs(skin.y+.25*skin.x));
   vec2 pick=anchor+(vec2(-615.,-1147.)+micro)*chart;
   float poreDepth=textureLod(plate,pick,.27).g-textureLod(plate,pick,3.95).g;
   float wetness=textureLod(plate,pick+vec2(.00014,-.00024),1.5).g-textureLod(plate,pick,1.5).g;
   float salt=gauss((wetness-.033)/.014);
   float focus=macro*ramp(162.,83.,abs(skin.x))*ramp(145.,64.,abs(skin.y));
   float flesh=ramp(.28,.56,src.r);
   face*=1.+(.078*bump+(5.7*poreDepth-1.48*wetness)*flesh)*focus;
   face+=vec3(.0031,.0040,.0045)*salt*focus*flesh;
 }
 float width=1.43+5.78*ramp(38.,78.,x)+1.82*ramp(-12.,-36.,x);
 float open=ramp(-width,width,dist)*ramp(-41.,-31.,x)*ramp(102.,69.,x);
 vec2 lashes=vec2(.0);
 if(dist>-5.6&&x>-52.&&x<109.)lashes=projectLashes(pix,lift,pupil);
 float lumaGate=1.-E(77.03,78.32,f);
 vec3 surf=mix(face,vec3(.003,.0028,.0036),lashes.x*blink*lumaGate);
 if(open<=.0)return surf;
 vec2 axis=rot(.216*turn)*(pix-vec2(4.,-5.)*turn);
 axis+=vec2(3.40,-3.41)*gauss((f-74.56)/.33);
 vec2 surface=axis/limbus;
 // Tilt the optical axis through a true projective plane. z is the
 // separation of entrance pupil and iris, in iris radii.
 float z=mix(1.1*span,6.9,turn);
 float sc=max(.44,1.-surface.y*tan(pitch)/z);
 vec2 q=surface/(sc*vec2(1.,cos(pitch)));
 vec3 view=normalize(vec3(-surface.x,-surface.y*cos(pitch)-z*sin(pitch),
                            z*cos(pitch)-surface.y*sin(pitch)));
 view=normalize(mix(-ray.d,view,turn));
 vec2 defocus=pupil*(.00089+.0053*turn+
           .012*turn*abs(q.y)+.015*blink*ramp(.18,.95,abs(q.x)));
 q+=defocus;
 float r=length(q);
 vec3 norm=normalize(vec3(q,sqrt(max(.02,2.24-r*r))));
 float hemi=ramp(.0,1.,.82-.45*q.x-.21*q.y);
 
 vec3 white=vec3(.087,.124,.163)*(.38+.83*hemi);
 float vessel=f3(vec3(q*vec2(7.,29.),.461)+.62*flow(vec3(q*13.,.48)));
 white*=1.+.178*vessel;
 white*=.48+.52*ramp(.0,34.,dist);
 white*=vec3(1.,.90,.82)+vec3(.017,.11,.163)*gauss((r-1.16)/.21);
 white*=1.-.23*gauss((r-1.02)/.053);
 white*=vec3(1.)-vec3(.011,.088,.102)*gauss((vessel-.17)*16.);
 vec3 iris=irisCloth(q,view,1.-.07*turn);
 iris*=1.-.38*ramp(.49,.99,r)*turn;
 iris*=1.-.24*blink*gauss((q.x-.53)/.26);
 vec3 glass=mix(iris,white,ramp(.954,1.079,r));
 float trough=ramp(-.18,19.+19.*lift,gap.x);
 float occlusion=trough*(.73+.27*ramp(.0,6.,gap.y));
 glass*=(.15+.85*occlusion)*(1.-.63*blink);
 glass*=1.-.34*ramp(16.,1.,dist);
 glass*=1.-.37*turn*ramp(.24,.87,q.x);
 float shadow=ramp(1.1,16.7,dist);
 glass+=vec3(.014,.010,.007)*gauss((dist-.86)/1.36)*blink;
 vec3 skyLight=cornealSky(q,view,norm,1.29-.69*turn);
 vec2 point=mix(vec2(-.207,.186)+view.xy*.43,vec2(-.072,.137),settle);
 vec2 contact=surface-point*vec2(1.,cos(pitch));
 vec3 highlight=catchLight(contact,vec2(0.),mix(.0165,.024,turn));
 float horizon=surface.y+.106*surface.x+.068*sq(surface.x)-.107+.09*turn;
 float stripe=ramp(.002,.089,horizon)*ramp(.244,.032,horizon);
 vec3 coast=vec3(.036,.073,.139)*(.64*stripe+.2*gauss(horizon/.017));
 coast*=.25+.75*gauss((surface.x-.211)/.56);
 glass+=(skyLight*(.27+.73*shadow)*(1.-.41*blink)+highlight*(1.-.42*turn)
          +coast*turn)*ramp(.4,6.,dist);
 float tear=gauss((gap.y-1.18)/(.66+.61*turn))*(.22+.53*sq(sin(x*.089-.37)))*sill;
 float corrugation=f3(vec3(.38*x,.41,2.48));
 glass+=vec3(.041,.063,.097)*tear*(.7+.72*corrugation);
 float waterFilm=gauss((gap.y-.81-.47*corrugation)/.47)*gauss((x-23.)/39.);
 glass+=vec3(.143,.204,.249)*waterFilm*sill*(.3+1.41*gauss((corrugation-.18)*11.))*blink;
 glass*=1.-.26*gauss((gap.x-3.)/2.41)*sill*blink;
 float lash=(1.-ramp(.09,.268,src.g))*ramp(17.,.85,dist)*ramp(-.2,3.5,dist);
 open*=1.-.92*lash;
 float upper=ramp(11.,.37,gap.x);
 glass*=1.-.16*upper*f3(vec3(.68*x,.19*gap.x,.24));
 glass*=1.-lashes.y*blink;
 glass=mix(glass,vec3(.0019,.0018,.0021),lashes.x*blink);
 return mix(surf,glass,lumaGate*open);
}
