// Shared lookup for underwater scattering, opaque skin and translucent bells.
uniform sampler3D irradianceWater;
float waveLight(vec3 p){
   vec3 uv=vec3((p.xz-vec2(.23,-6.61)-vec2(.415,1.022)*(-p.y-4.27))/21.+.5,-p.y/8.54);
   vec3 d=min(uv,vec3(1.)-uv);
   float coverage=smoothstep(.004,.084,min(d.x,min(d.y,d.z)));
   float lum=textureLod(irradianceWater,clamp(uv,.001,.999),.0).x;
   return mix(1.,lum,coverage);
}

// Downwelling light falls behind the swimming school, shifting the shafts
// and the illumination on other swimmers. Ambient sky light remains.
uniform sampler2DShadow sunDepth;
uniform float shadowAmount;
float solarVisibility(vec3 p,float width){
   if(shadowAmount<.0001)return 1.;
   vec2 uv=(p.xz-p.y*vec2(-.278,-.685)/.67-vec2(.23,-8.95))/22.+.5;
   vec2 safe=min(uv,1.-uv);
   float fade=smoothstep(.002,.06,min(safe.x,safe.y))*shadowAmount;
   if(fade<.0001)return 1.;
   float d=(1.-p.y-.041)/12.;
   vec2 a=vec2(.88,.44)*width/22.,b=vec2(-a.y,a.x);
   float lit=textureLod(sunDepth,vec3(uv+a,d),.0)+textureLod(sunDepth,vec3(uv-a,d),.0)
             +textureLod(sunDepth,vec3(uv+b,d),.0)+textureLod(sunDepth,vec3(uv-b,d),.0);
   return mix(1.,.25*lit,fade);
}
