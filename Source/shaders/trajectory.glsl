
// The translating cell frame is expressed in red cell radii. The local -Z
// axis points toward the iris root, Y runs tangentially, X points out.
struct Frame {vec3 o;vec3 d;};
uniform vec4 pathA; // camera x,y,z and bank
uniform vec4 pathB; // fixation x,y,z and focal length
uniform vec2 pathC; // aperture and displacement of the focus plane
Frame trajectory(vec2 p){
 vec3 cam=pathA.xyz, target=pathB.xyz;
 float roll=pathA.w;
 float focal=pathB.w;
 float focus=length(cam-target)+pathC.y;
 // Close the stop while crossing the thin anterior structures, then
 // open again on the macroscopic iris. Preserve fine parallax at 69 s.
 float pupil=pathC.x*(1.-.61*E(68.17,68.96,filmTime)*(1.-E(69.51,70.44,filmTime)));
#if defined(IN_VESSEL) || defined(THROUGH_VESSEL)
 if(filmTime<66.12){
    float clock=t-61.55;
    float phase=beatPhase;
    float pulse=.52*sin(phase)+.28*sin(2.*phase);
    float outCell=E(61.63,64.04,t);
    vec3 body=red[0].centre.xyz;body.xy+=vesselAxis(body.z);
    vec3 old=body+vec3(.28+.62*outCell,-.14+.64*sin(clock*1.28)+.042*pulse,.58+2.65*outCell);
    float e=E(64.46,65.47,filmTime);
    cam=mix(old,cam,e);
    target=mix(body,target,E(64.62,66.12,filmTime));
    focus=length(cam-target)+mix(-.14,pathC.y,e);
    roll=mix(-.28+.18*clock,roll,e);
    focal=mix(.968,focal,e);
    pupil=mix(.014+.044*outCell,pathC.x,e);
 }
#endif
 mat3 M=aim(cam,target);
 vec3 rd=M*normalize(vec3(rot(roll)*p,focal));
 vec3 a=M*vec3(aperture(),0.)*pupil;
 return Frame(cam+a,normalize(rd*focus-a));
}
Frame toStroma(Frame b){
  return Frame(vec3(772.-b.o.z,b.o.y,b.o.x),vec3(-b.d.z,b.d.y,b.d.x));
}
