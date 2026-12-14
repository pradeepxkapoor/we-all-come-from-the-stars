// The only text in the film. Keep a short interval of pure darkness first.
vec3 scene(vec2 p){
 float opacity=E(82.44,83.46,t)*(1.-E(85.48,85.985,t));
 float size=1.446+.029*E(82.49,86.20,t);
 vec2 uv=vec2(p.x,-p.y-.006)*vec2(1.,6144./544.)/size+.5;
 float letter=texture(plate,clamp(uv,vec2(.0001),vec2(.9999))).r;
 vec3 ivory=vec3(.973,.927,.854)*(.95+.025*p.x);
 return letter*ivory*opacity*opacity;
}
