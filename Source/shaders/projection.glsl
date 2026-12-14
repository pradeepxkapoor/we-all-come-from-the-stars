#define PORTRAIT_CHART
// The portrait and the metres-scale figure share exactly the same
// projection while the cheek, chin, hair and collar pass between them.
const vec2 anchor=vec2(.59318,.24626);
const vec2 chart=vec2(.0001,-1./5625.);

// Start the physical retreat while the portrait pullback still
// has momentum. Both views share this integral of smoothstep. The
// midpoint and the later speed stay locked to the night seascape.
float departure(){
 const float span=1.43;
 float v=sat((t-75.73)/span);
 return sat((span*v*v*v*(1.-.5*v)+max(0.,t-77.16))/4.875);
}
float retreat(float u){return 1.-pow(1.-u,3.24);}
float dolly(float u){return exp(mix(log(.322),log(11.87),retreat(u)));}
float portraitZoom(){
 float drive=E(71.96,76.61,t);
 float zoom=exp(mix(log(.0221),log(1.075),drive));
 return zoom*exp(.043*E(75.81,76.69,t))*dolly(departure())/.322;
}
float portraitRoll(){
 float swing=E(72.16,73.76,t);
 return mix(.182,-.154,swing)*(1.-E(73.74,75.91,t));
}
vec2 headChart(vec2 plane,float zoom){
 float breath=sin((t-73.45)*2.08);
 vec2 center=mix(anchor,vec2(.439,.42),ramp(.085,.92,zoom));
 vec2 uv=center+plane*chart;
 uv.y+=.037*E(75.44,76.86,t);
 uv.x+=.0045*breath*E(73.36,74.92,t);
 uv+=vec2(-.0022,.0039)*breath*ramp(.35,.89,uv.y);
 uv.x+=.0015*sin(1.32*t+uv.y*28.)*ramp(.65,.98,uv.x);
 return uv;
}
vec3 portraitOrigin(vec2 p,float z){
 float zoom=portraitZoom();
 vec2 uv=headChart(rot(portraitRoll())*p*zoom*5625.,zoom);
 vec2 section=(uv*vec2(1066.,600.)-vec2(632.,105.))*vec2(.000437,-.000437);
 vec2 xy=vec2(.021,1.722)+section;
 float inhale=.5+.5*sin(2.32*(t-75.23));
 xy.x+=.004*inhale;
 xy.y=xy.y*(1.+.0024*inhale)+.0022;
 return vec3(xy,z);
}

vec3 galacticFocus(vec3 d,float blur){
 vec3 facing=normalize(vec3(-.725,.395,-.48));
 mat3 rig=aim(vec3(0),facing);
 vec3 a=transpose(rig)*d;
 a.xy=rot(-.43)*a.xy;
 float ra=TAU*(.742-.5),lat=PI*(.5-.654);
 vec3 eq=vec3(cos(ra)*cos(lat),sin(lat),sin(ra)*cos(lat));
 vec3 east=vec3(-sin(ra),0,cos(ra));
 vec3 up=normalize(cross(east,eq));
 vec3 ray=normalize(mat3(east,up,eq)*a);
 vec3 fine=sky(ray,blur),field=sky(ray,max(2.18,blur));
 vec3 diffuse=sky(ray,max(4.6,blur));
 vec3 points=max(vec3(0),fine-field*1.10);
 vec3 milky=max(vec3(0),(.66*field+.34*diffuse)-vec3(.0039,.0037,.0035));
 vec3 core=pow(milky,vec3(1.27))*vec3(5.4,6.4,8.8);
 vec3 stars=vec3(1.16,1.42,1.89)*points;
 return stars+core+field*vec3(.18,.27,.48);
}

vec3 galactic(vec3 d){return galacticFocus(d,.0);}
vec3 duskPortrait(vec2 p){
   // Use the very same lens direction in the portrait and the long shot.
   // Distant starlight resolves behind the face through a moving pupil.
   float u=departure();
   float travel=retreat(u);
   float yaw=mix(.0,.422,E(.04,.75,u));
   float tilt=mix(-.024,.266,E(.18,.93,travel));
   vec3 dir=vec3(-sin(yaw),tan(tilt),-cos(yaw));
   mat3 m=aim(vec3(.0),dir);
   float sharp=E(76.27,78.15,t);
   float faint=E(73.31,75.96,t);
   float focal=mix(1.08,.849,travel);
   vec3 d=m*normalize(vec3(p-vec2(mix(.185,.186,travel),.0)+(.027-.025*sharp)*aperture(),focal));
   vec3 light=galacticFocus(d,mix(4.2,1.18,sharp));
   vec3 air=mix(vec3(.021,.047,.078),vec3(.0019,.006,.019),ramp(-.5,.7,p.y));
   air+=vec3(.011,.009,.008)*gauss((p.y-.036)*5.)*faint;
   return air+light*(.065+.13*sharp)*faint*ramp(-.116,.248,d.y);
}
