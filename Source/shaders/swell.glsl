// Shared between the film camera and forward solar transport.
// Three instants in time for each of four independently tiling bands.
// XY are slopes, Z is elevation in metres, W measures crest compression.
uniform sampler2DArray seaBands;
const vec4 oceanSpan=vec4(47.71,6.783,1.187,.185);
vec4 seaBand(vec2 p,int band,float phase,float lod){
   vec2 uv=p/oceanSpan[band];
   float k=2.*clamp(phase,0.,1.);
   float layer=float(band)+4.*min(1.,floor(k));
   vec4 a=textureLod(seaBands,vec3(uv,layer),lod);
   vec4 b=textureLod(seaBands,vec3(uv,layer+4.),lod);
   return mix(a,b,k-min(1.,floor(k)));
}
vec3 solarWave(vec2 p){
   vec3 ocean=textureLod(seaBands,vec3(p/oceanSpan.x,4.),0.).xyz;
   ocean+=textureLod(seaBands,vec3(p/oceanSpan.y,5.),1.35).xyz;
   // Shorter ripples scatter direct sun across neighbouring cells.
   return ocean;
}
