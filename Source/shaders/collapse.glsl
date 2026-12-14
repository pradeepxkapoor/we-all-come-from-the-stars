// An opacity cut through the concentric burning zones of an evolved star.
// The iron-rich core loses support. The outer layers lag the infall.
vec3 scene(vec2 p){
 float a=t-21.61;
 float fail=E(23.22,25.07,t);
 float pinch=E(23.91,24.91,t);
 float base=E(21.53,23.44,t);
 float d=1.22+.34*base+.51*fail;
 vec3 ro=vec3(.204*sin(a*.68),.113*cos(a*.72),d);
 // Shells shear past one another as support fails. A broad dipole
 // moves the infall off axis before the last rapid contraction.
 vec3 polar=normalize(vec3(.43,.78,-.41));
 vec3 rd=filmray(rot(.24*a)*p,ro,vec3(0),1.16-.18*base);
 float off=length(cross(ro,rd));
 vec3 col=vec3(0.);float tr=1.;
 float dd=.0058/max(quality,.32);
 float dist=dd*rng()+max(0.,d-1.39);
 float size=.306-.10*base-.185*pinch;
 float depth=0.;
 for(int i=0;i<1420;i++,dist+=dd){
   if(dist>d+1.48||tr<.006)break;
   vec3 v=ro+rd*dist;
   float r=length(v);
   vec3 dir=v/max(r,.00001);
   vec3 adv=spin(v,.23*a/(.29+r)+1.2*r,normalize(vec3(.39,1.,-.2)));
   float shrink=E(23.65+.98*r,24.97+.32*r,t);
   float drag=r/(1.-.58*shrink);
   vec3 h=adv*(drag/max(.005,r));
   vec3 g=flow(h*3.8+vec3(-.22*a,.2*a,.0));
   float u=f3(h*11.+2.*g+a*.17);
   float n0=fn(h*41.+3.2*g+u*2.+a*.14,4,.55);
   float fi=exp(min(2.2,2.6*n0+1.09*u));
   float waves=fn(dir*3.1+g*.42,3,.58);
   float q=drag+.056*g.x+.106*u+.017*n0+.052*waves;
   fi*=.26+.95*ramp(-.13,.22,waves+.23*g.y);
   float hot=gauss((q-.362)*59.);
   float shell=gauss((q-.538)*29.)+.23*gauss((q-.592)*81.);
   float outer=gauss((q-.854)*12.);
   vec3 inward=spin(dir,.46*a+2.18*r+.53*shrink,polar);
   float wind=fn(inward*5.4+.52*g+vec3(.13*a,.37*a,.29*a),4,.59);
   float ratio=r/max(.019,size);
   float tide=dot(inward,polar)*dot(inward,vec3(-.75,.41,.13));
   vec3 streamline=inward*(18.9+2.1*wind)+flow(6.2*inward+wind+.21*a)*2.33;
   float ridge=fn(streamline+dir*(ratio*.84+4.75*a)+.78*g,4,.57);
   float rivulet=gauss((ridge+.066+.36*wind+.062*n0)*18.);
   float offset=(wind*.109+tide*.207+ridge*.032)*(1.+.71*fail);
   float line=(ratio-1.-offset-.047*u);
   float ring=gauss(line*15.8);
   float core=ramp(.04,-.15,line);
   float streams=gauss((ratio-1.43)*1.82)*ramp(.31,-.13,wind+.27*waves);
   float plumes=gauss((line-.19-.52*wind-.36*u-.13*ridge)*10.3);
   float inflow=exp(clamp(4.3*ridge+1.15*u,-3.,2.93))*(.091+1.54*rivulet);
   float curtain=gauss((drag-.56-.207*wind-.128*waves)*24.)*exp(2.74*n0);
   float gap=1.-ramp(-.4,.9,dot(normalize(ro),dir)+.31*g.x);
   float jet=gauss((fn(dir*12.+dir*1.34*a+4.*g,3,.63)-.01)*11.)*shrink;
   float radiate=exp(-r*3.)*jet*1.14*fail;
   float ashes=hot+shell+outer;
   float glow=1.-E(24.27,24.91,t);
   vec3 iron=mix(vec3(.88,.45,.19),vec3(.44,.64,1.02),base);
   vec3 emit=vec3(1.3,.52,.21)*hot*4.8+vec3(.45,.046,.009)*shell*5.4+vec3(.59,.045,.003)*outer;
   emit*=fi*gap*glow*base;
   float cell=exp(clamp(2.88*wind+1.4*n0+1.79*ridge,-3.1,1.9));
   vec3 hotAsh=mix(vec3(1.64,.316,.041),vec3(1.05,.50,.19),ramp(.34,.01,wind));
   vec3 boundary=mix(iron,vec3(.053,.28,.741),base*ramp(-.19,.28,wind+.46*ridge)*.82);
   emit+=boundary*(ring*13.2+core*1.91)*(.27+.44*fi+.25*cell)*(1.+.31*fail);
   // The near hemisphere is optically cut back. Narrow streams 
   // remain visible against the colder shell during infall.
   float viewCut=.18+.82*ramp(.29,.49,off+wind*.14+.147*waves);
   float furrow=gauss((wind-.143+.16*ridge+.15*u)*6.9);
   float darkening=.25+.75*ramp(.12,.43,off+wind*.17);
   emit+=base*(1.-pinch*.88)*viewCut*(
       plumes*boundary*(.84+2.05*cell)+
       streams*mix(iron,hotAsh,.39+.33*fail)*inflow*(.92+2.71*fail)*(.29+1.87*furrow)+
       curtain*hotAsh*gap*glow*(.51+.81*rivulet));
   emit+=hotAsh*ashes*inflow*(.09+.36*base)*(.12+gap*.93)*glow*darkening;
   emit+=vec3(.33,.51,.81)*radiate*fi*darkening;
   col+=tr*dd*emit;
   tr*=exp(-dd*(core*21.+ashes*gap*2.41+fi*.098+streams*inflow*.69+curtain*gap*.88));
 }
 col+=psf(vec2(off,0.),.012+size*.29)*mix(vec3(.63,.32,.115),vec3(.45,.66,1.),base)*.24;
 col*=1.-.987*E(24.81,25.21,t);
 return col;
}
