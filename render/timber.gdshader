shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
global uniform float world_clock;
#include "res://render/sky.gdshaderinc"
varying vec3 pos;
uniform vec3 tracked=vec3(0.,-100.,0.);
varying vec3 delta;
void vertex(){pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz; delta=(pos-tracked)*mat3(MAIN_CAM_INV_VIEW_MATRIX);}
void fragment(){
	if(tracked.y>-90. && delta.z>0.){
		float threshold=fract(dot(floor(FRAGCOORD.xy),vec2(.25,.5625)));
		if(length(delta.xy*vec2(1.,.78))<.66+.54*threshold){discard;}
	}
	vec3 p=floor(pos*19.);
	float grain=fract(dot(p,vec3(.718,.312,.537))*.41+dot(p.xz,p.yx)*.031);
	ALBEDO=pow(COLOR.rgb,vec3(1.78))*(.83+.32*floor(grain*4.)/3.)*sky_shade(pos.xz,world_clock);
	EMISSION=ALBEDO*.105;
	ROUGHNESS=1.;
}
