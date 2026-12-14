// Source pixels are scene-linear. Camera gathers in radiance, then exposes once.
uniform sampler2D frame;
uniform float grain;
uniform float lensScale;
vec3 veil(vec2 st,float l){
 vec2 u=vec2(exp2(l)/R.x,0.),v=vec2(0.,exp2(l)/R.y);
 return .25*(textureLod(frame,st+.55*u+.32*v,l).rgb+textureLod(frame,st-.55*u-.32*v,l).rgb+
 textureLod(frame,st+.32*u-.55*v,l).rgb+textureLod(frame,st-.32*u+.55*v,l).rgb);
}
// A single print transform after the shutter closes. All scene transitions
// and lens scatter are already integrated. t here is absolute movie time.
// OKLab uses linear sRGB primaries, shared by the target BT.709 display.
// Inverse of the first OKLab matrix, taking cubed LMS values back to RGB.
vec3 printRGB(vec3 v){
    return vec3(dot(v,vec3(4.0767416621,-3.3077115913,.2309699292)),
                dot(v,vec3(-1.2684380046,2.6097574011,-.3413193965)),
                dot(v,vec3(-.0041960863,-.7034186147,1.7076147010)));
}
vec3 printColor(vec3 rgb){
    // The original fade and title have their own density and white point.
    if(t>=86.)return rgb;
    vec3 cone=vec3(dot(rgb,vec3(.4122214708,.5363325363,.0514459929)),
                   dot(rgb,vec3(.2119034982,.6806995451,.1073969566)),
                   dot(rgb,vec3(.0883024619,.2817188376,.6299787005)));
    vec3 root=pow(max(vec3(0.),cone),vec3(1./3.));
    float L=dot(root,vec3(.2104542553,.7936177850,-.0040720468));
    vec2 ab=vec2(dot(root,vec3(1.9779984951,-2.4285922050,.4505937099)),
                 dot(root,vec3(.0259040371,.7827717662,-.8086757660)));
    float C=length(ab);
    // The two portraits are cool-lit, so protect both the quieter tones
    // of the face in shade and the warmer skin hues in light.
    float face=1.-smoothstep(4.63,5.51,t)
              +smoothstep(74.08,75.34,t)*(1.-smoothstep(79.47,80.76,t));
    float warm=smoothstep(.68,.98,dot(ab,vec2(.779,.627))/max(.0001,C));
    float skin=face*max(1.-smoothstep(.036,.087,C),.82*warm);
    float band=smoothstep(.055,.248,L)*(1.-smoothstep(.71,.98,L));
    float amount=band*(1.-.615*skin)*(1.-smoothstep(84.90,86.,t));
    // Lift muted chroma most. Retain open shadows and ease the response
    // into reflected white. Strong red and amber need less chroma and a
    // little more lightness to preserve detail near the gamut boundary.
    float rich=smoothstep(.18,.39,C/max(.02,L));
    float gain=(.239-.118*smoothstep(.048,.173,C))*(1.-.745*rich)
               *smoothstep(.0025,.012,C);
    float lift=.033*(L-.348)+.00235+.026*rich*(1.-smoothstep(.39,.69,L));
    // In cube-root LMS, an equal offset changes L alone. Scaling the
    // displacement from neutral scales a and b without rotating hue.
    vec3 delta=amount*(root*(lift/max(.001,L))+(root-L)*gain);
    // RGB(root+u*delta) is a cubic in u. Bound each coefficient by sign
    // to fit the color smoothly into the remaining headroom of all three
    // channels. A shared u preserves hue even on very saturated colors.
    vec3 k=printRGB(3.*root*root*delta);
    vec3 h=printRGB(3.*root*delta*delta);
    vec3 g=printRGB(delta*delta*delta);
    vec3 hi=max(k,0.)+max(h,0.)+max(g,0.);
    vec3 lo=max(-k,0.)+max(-h,0.)+max(-g,0.);
    vec3 pressure=max(hi/max(1.-rgb,1.e-9),lo/max(rgb,1.e-9));
    float p=max(pressure.r,max(pressure.g,pressure.b));
    float excess=max(0.,p-.50);
    float u=(.50+.364*excess/(.364+excess))/max(p,.50);
    return rgb+u*(k+u*(h+u*g));
}
vec3 tonemap(vec3 a){
   // Soft shoulder and reduced saturation close to white.
   a=max(a,vec3(0));
   float l=dot(a,vec3(.26,.65,.09));
   // Compress the white point gently so contours survive inside the
   // plasma and sunlit cloud edges. Work in linear luminance.
   float k=max(a.r,max(a.g,a.b));
   float knee=max(0.,k-.62);
   a*=min(1.,(.62+knee/(1.+.26*knee))/max(.00005,k));
   l=dot(a,vec3(.26,.65,.09));
   a=mix(a,vec3(l),.039+.35*smoothstep(1.63,4.61,l));
   vec3 ac=(a*(2.51*a+.03))/(a*(2.43*a+.59)+.14);
   ac=clamp(ac,0.,1.);
   return pow(clamp(printColor(ac),0.,1.),vec3(.455));
}
void main(){
 vec2 uv=gl_FragCoord.xy/R;
 vec2 p=uv-.5;
 vec3 rgb=textureLod(frame,uv,0).rgb;
 float lod=max(0.,log2(R.y/1080.));
 vec3 soft=.24*veil(uv,1.+lod)+.24*veil(uv,2.+lod)+.19*veil(uv,3.+lod)+.16*veil(uv,4.+lod)+.11*veil(uv,5.+lod)+.06*veil(uv,6.+lod);
 // A bounded luminance contrast transfer preserves edge hue and
 // gives low contrast strands separation at two optical frequencies.
 vec3 fine=veil(uv,1.+lod), middle=veil(uv,3.4+lod);
 vec3 grey=vec3(.259,.665,.076);
 float a=max(.0,dot(rgb,grey)),b=max(.0,dot(fine,grey)),c=max(.0,dot(middle,grey));
 float m1=(a-b)/(.082+.7*a+.5*b);
 float m2=(b-c)/(.16+.77*b+.62*c);
 float detail=clamp(.195*m1+.107*m2,-.127,.124);
 float mask=(1.-smoothstep(2.,8.,a))*smoothstep(.002,.044,a)*(1.-smoothstep(84.9,86.1,t));
 rgb*=exp(mask*detail);
 rgb=(rgb*.986+min(soft,vec3(6.4))*vec3(.038,.035,.034)*lensScale);
 rgb*=1.-.6*dot(p,p);
 vec3 col=tonemap(rgb);
 float y=dot(col,vec3(.2126,.7152,.0722));
 float g=hash12(gl_FragCoord.xy+floor(t*24.)*17.)+hash12(gl_FragCoord.yx*1.592+floor(t*24.)*3.)-1.;
 col+=.012*grain*g*(.22+1.25*sqrt(y)*(1.6-y));
 col+=vec3(.002,.004,.008)*(1.-smoothstep(0.,.5,y));
 frag=vec4(clamp(col,0.,1.),1.);
}
