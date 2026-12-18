shader_type spatial;
render_mode cull_disabled;
uniform float amount = 0.0;
uniform float height = 1.0;
uniform float bloom = 0.0;
void vertex(){
 vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 VERTEX.x+=amount*smoothstep(0.,height,VERTEX.y)*(sin(1.75*TIME+p.x*0.7+p.z*.37)+.24*sin(4.*TIME+p.z*2.));
}
void fragment(){
 ALBEDO=COLOR.rgb;
 EMISSION=COLOR.rgb*bloom*smoothstep(.12,.38,COLOR.b+COLOR.r-COLOR.g);
 ROUGHNESS=.88;
}
