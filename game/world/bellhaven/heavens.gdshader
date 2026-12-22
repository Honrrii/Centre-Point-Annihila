shader_type sky;
uniform float daylight=1.0;
uniform float amber=0.0;
uniform float phase=0.0;
uniform float drift=0.0;
uniform float overcast=0.0;
uniform vec3 solar=vec3(0.0,1.0,0.0);
uniform vec3 lunar=vec3(0.0,1.0,0.0);
float grain(vec2 p){
 vec3 h=fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));
 h+=dot(h,h.yzx+33.33);
 return fract((h.x+h.y)*h.z);
}
float field(vec2 p){
 vec2 i=floor(p),f=fract(p); f=f*f*(3.0-2.0*f);
 return mix(mix(grain(i),grain(i+vec2(1.,0.)),f.x),mix(grain(i+vec2(0.,1.)),grain(i+vec2(1.)),f.x),f.y);
}
void sky(){
 vec3 d=EYEDIR;
 float h=clamp(d.y,0.,1.);
 vec3 top=mix(vec3(.006,.009,.051),vec3(.042,.31,.78),daylight);
 vec3 rim=mix(vec3(.088,.107,.235),vec3(.76,.89,1.),daylight);
 rim=mix(rim,vec3(1.55,.48,.17),amber);
 top=mix(top,vec3(.108,.083,.32),amber*.75);
 vec3 col=mix(rim,top,pow(h,.46));
 vec2 uv=d.xz/(h+.14);
 vec2 pt=uv*3.1+vec2(drift,0.);
 float n=.56*field(pt)+.27*field(pt*2.15)+.12*field(pt*5.3)+.05*field(pt*10.);
 float cloud=smoothstep(.52,.588,n)*smoothstep(.01,.16,h);
 float glow=max(0.,dot(d,solar));
 vec3 lit=mix(vec3(.055,.058,.16),vec3(1.26,1.22,1.15),daylight);
 lit=mix(lit,vec3(1.51,.76,.42),amber);
 vec2 st=d.xz/(h+1.)*330.;
 float spark=step(.993,grain(floor(st)))*(1.-smoothstep(.035,.27,length(fract(st)-.5)));
 col+=spark*(1.-daylight)*smoothstep(.04,.21,h);
 col+=vec3(1.,.66,.32)*(pow(glow,24.)*.76+smoothstep(.99953,.99976,glow)*4.)*daylight;
 float md=distance(d,lunar);
 float moon=1.-smoothstep(.041,.044,md);
 float side=dot(d,normalize(cross(lunar,vec3(0.,1.,0.))))/.043;
 float face=sqrt(max(0.,1.-pow(min(md/.043,1.),2.)));
 float disk=smoothstep(-.06,.06,face*cos(phase)+side*sin(phase));
 col+=vec3(.58,.82,1.)*(moon*disk*2.+.29*exp(-md*8.))*(1.-daylight);
 col=mix(col,lit*(.65+.42*smoothstep(.54,.68,n)),cloud*.94);
 if(overcast>.001){
  // A low, slow blanket with thinner places; the sun is only a brighter patch.
  float m=.5*field(uv*.9+vec2(drift*1.4,3.))+.3*field(uv*2.3+vec2(drift*2.,9.))+.2*field(uv*6.1);
  vec3 grey=mix(vec3(.022,.028,.052),mix(vec3(.40,.45,.52),vec3(.80,.83,.86),m)*(1.+.35*pow(glow,6.)),daylight);
  grey=mix(grey,grey*vec3(1.12,.86,.74),amber*.6);
  col=mix(col,mix(grey,grey*.8,h),overcast*smoothstep(-.1,.75,overcast*1.3-.3+m*.45));
 }
 COLOR=mix(vec3(.032,.036,.061)+daylight*vec3(.21,.19,.13),col,smoothstep(-.16,.0,d.y));
}
