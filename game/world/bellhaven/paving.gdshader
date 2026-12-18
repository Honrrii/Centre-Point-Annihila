shader_type spatial;
varying vec2 street;
void vertex(){ street=(MODEL_MATRIX*vec4(VERTEX,1.0)).xz; }
void fragment(){
 vec2 p=street*vec2(2.15,3.2);
 p+=.018*sin(p.yx*4.7)+.008*cos(p*11.0);
 p.x+=.5*mod(floor(p.y),2.0);
 float r=fract(sin(dot(floor(p),vec2(23.74,86.95)))*4238.13);
 vec2 q=abs(fract(p)-.5);
 float d=length(max(q-.33,vec2(0.0)));
 float fade=1.0-smoothstep(9.,30.,length(VERTEX));
 float edge=smoothstep(.114,.165,d);
 vec3 color=mix(vec3(.28,.188,.14),vec3(.68,.54,.37),r);
 color+=.055*sin(4.*p.x+2.*p.y)*cos(4.*p.y);
 color+=.13*smoothstep(.08,.135,d);
 ALBEDO=mix(vec3(.43,.32,.235),mix(color,vec3(.17,.115,.085),edge),fade);
 ROUGHNESS=.87;
}
