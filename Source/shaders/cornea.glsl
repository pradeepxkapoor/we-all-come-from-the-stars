// The visible depth of the iris is shallow relative to the corneal dome.
// Relief uses luminance as a height proxy. All the shadow taps follow
// the same deformed pupil coordinates as the pigment.
vec3 irisDepth(vec3 pigment,vec2 uv,vec2 direction,float r,float pupil,float lod,vec2 view){
   float coverage=ramp(pupil-.003,pupil+.041,r)*ramp(1.03,.91,r);
   if(coverage<.001)return pigment;
   vec2 shear=vec2(view.x,-view.y)*.00215;
   vec3 material=textureLod(plateB,uv,lod).rgb;
   float height=luma(material);
   float groove=.0;
   float prev=height;
   float top=height;
   vec2 key=normalize(vec2(-.83,.47)+vec2(.16,-.26)*view);
   vec2 st=uv+(height-.50)*shear;
   for(int i=1;i<=6;i++){
     float z=float(i)*.000665;
     vec2 a=st+z*(key+.62*shear*101.);
     float depth=luma(textureLod(plateB,a,lod+.12*float(i)).rgb);
     top=max(top,depth-.038*float(i));
     groove+=clamp(depth-prev,-.096,.096)/float(i);
     prev=depth;
   }
   float shadow=exp(-2.52*(top-height));
   float diffuse=clamp(1.-1.57*groove,.58,1.42);
   vec3 h=vec3(direction*121.,r*8.61);
   vec3 weave=vec3(direction*519.,r*19.4)+1.32*flow(.37*h)+flow(1.44*h);
   float interlace=fn(weave,3,.63);
   float filament=gauss((interlace-.12+.23*groove)*21.);
   float fold=gauss((r-pupil-.154+.098*f3(h*.28)+.025*interlace)*19.);
   float lensing=gauss((r-.71+.039*direction.x+.056*direction.y+.18*view.x)*7.);
   float farLight=pow(sat(.43-.38*direction.x-.45*direction.y),2.);
   vec3 body=pigment*(.34+.66*shadow)*diffuse;
   body*=max(.11,.97+.23*interlace+.22*filament+.18*fold-.43*groove);
   body+=vec3(.026,.066,.096)*farLight*lensing*(.27+1.3*filament)*height;
   body+=vec3(.119,.061,.014)*fold*height*(.19+.71*filament)*shadow;
   body*=1.-.41*gauss((r-.962)*17.);
   return mix(pigment,body,coverage);
}
// The grazing reflection picks up the low band of the sea. Detail in
// the horizon is blurred where the wet surface curves away from us.
vec3 reflectedCoast(vec3 r,float cosine,float tilt){
   vec3 q=r;
   q.xy=rot(tilt)*q.xy;
   float elevation=q.y+.303+.087*q.x;
   float shore=.081*f5(vec3(4.12*q.x,1.27*q.z,15.89))+.022*f3(18.*q);
   float edge=ramp(shore-.026,shore+.045,elevation);
   float line=gauss((elevation-shore)*33.);
   float gleam=ramp(.46,.93,q.z);
   float s=.023+.87*pow(1.-sat(cosine),5.);
   float cloud=ramp(-.23,.42,f3(5.9*q+.35*flow(q*7.)));
   vec3 air=mix(vec3(.29,.42,.69),vec3(.062,.185,.43),ramp(.0,.28,elevation));
   air*=edge*(.43+.66*cloud)*(.52+.37*q.x);
   air+=vec3(.077,.14,.29)*(1.-edge)*(.24+.6*gauss((elevation+.086)*22.));
   air+=vec3(.53,.384,.206)*line*gleam;
   return s*air*ramp(-.26,.38,q.z);
}
vec3 skinLight(vec3 col,vec3 detail,float side,float mixAmount){
   // Low-frequency light diffuses below the skin. A tight lobe
   // from the surface of the original droplets retains its own tint.
   vec3 cooled=col*vec3(1.015,1.046,1.006);
   vec3 warmth=vec3(1.25,1.032,.933);
   vec3 subsurface=cooled*mix(vec3(1.),warmth,clamp(side,0.,1.));
   vec3 fibre=clamp(detail,vec3(-.096),vec3(.105));
   float oil=pow(sat(.52+.52*side),2.3)*ramp(.093,.55,luma(col));
   subsurface*=1.+clamp(luma(fibre)*1.82,-.158,.170);
   subsurface+=oil*(vec3(.016,.025,.034)+.36*max(fibre,vec3(0)));
   return mix(col,subsurface,mixAmount);
}
