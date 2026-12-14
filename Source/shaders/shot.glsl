// Both views sample an identical transition in film coordinates. A feature
// crossing the lens can therefore reveal the new scale locally.
float crossing(vec2 p){
 float u=progression;
 if(joinIndex==0||weight<.0)return 1.;
 float fade=ramp(.0,1.,u);
 vec3 xyz=vec3(p*3.71+.6*u,u*.68);
 float r=length(p);
 if(joinIndex==2||joinIndex==3){
    float m=fn(xyz+flow(2.8*xyz)*.73,5,.54);
    float g=joinIndex==2?.46-r*.45+p.y*.08+.34*p.x:.35-.24*p.x;
    fade=ramp(-.27,.45,u*1.58-.48-g-.36*m);
    fade=mix(ramp(.0,1.,u),fade,4.*u*(1.-u)*.74);
 }
 if(joinIndex==6)fade=E(.18,.82,u);
 // Pass seven shares the same camera, source and volume integrator.
 // The programs coincide here after settling has completed.
 if(joinIndex==9){
    vec2 C=p-vec2(.064,.01);
    float mask=length(C*vec2(.91,1.))
       +.034*sin(4.*atan(C.y,C.x)+.69)*ramp(.0,.45,length(C))+.031*f3(vec3(6.*C,.26*filmTime));
    // Let the bell open from the middle. A broad, staggered trailing
    // edge replaces the last uniform jump in coverage at the rim.
    float openBell=ramp(-.196,.243,1.79*u-.411-.87*mask);
    float sweep=E(.312+.201*mask,.719+.153*mask,u);
    fade=1.-(1.-openBell)*(1.-sweep);
 }
 if(joinIndex==10){
    // The near membrane clears along the direction of the molecular
    // orbit. Keep soft edges moving past the iron as the lens turns.
    float edge=length((p-vec2(-.051,.014))*vec2(.84,1.));
    float ring=ramp(-.29,.35,u*1.52-.391-.84*edge+.164*p.x-.102*p.y);
    fade=mix(fade,ring,4.*u*(1.-u)*.83);
 }
 if(joinIndex==11){
   float front=length(p)+.037*f3(vec3(p*7.7,t*.69));
   float gain=ramp(.21,.87,1.77*u-.47+.87*front);
   fade=mix(fade,gain,ramp(.0,.29,u)*(1.-ramp(.78,1.,u)));
 }
#ifdef PORTRAIT_CHART
 if(joinIndex==15){
    // Hand the lower folds to the matching geometry while they still
    // fill the frame. Leave the eyes on their original focus cue.
    float z=portraitZoom();
    vec2 uv=headChart(rot(portraitRoll())*p*z*5625.,z);
    float collar=ramp(.708,.961,uv.y-.052*sq(uv.x-.45));
    fade=mix(E(79.315,79.614,filmTime),E(79.058,79.245,filmTime),collar);
 }
#endif
 return chapter==joinIndex ? fade : 1.-fade;
}
void main(){
 vec2 p=(gl_FragCoord.xy+jitter-.5*R)/R.y;p.y=-p.y;
 float coverage=abs(weight)*crossing(p);
 if(coverage<1.e-8){frag=vec4(0);return;}
 vec3 v=scene(p);
 if(any(isnan(v))||any(isinf(v)))v=vec3(0);
 frag=vec4(safeLight(v)*coverage,coverage);
}
