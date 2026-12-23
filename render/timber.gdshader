shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
global uniform float world_clock;
#include "res://render/sky.gdshaderinc"
// Vertex alpha marks hand-painted roof tiles and heraldry, never opacity.
instance uniform vec4 banner : source_color = vec4(0.);
instance uniform float decay = 0.;
instance uniform float crumbling = 0.;
varying float elevation;
varying vec3 pos;
uniform vec3 tracked=vec3(0.,-100.,0.);
varying vec3 delta;
void vertex(){
	elevation=VERTEX.y;
	if(crumbling>0.){
		float k=1.-crumbling;
		VERTEX.x+=elevation*(sin(k*11.)*.037+.19*k);
		VERTEX.y*=1.-.81*k*k;
	} pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz; delta=(pos-tracked)*mat3(MAIN_CAM_INV_VIEW_MATRIX);}
void fragment(){
	if(tracked.y>-90. && delta.z>0.){
		float threshold=fract(dot(floor(FRAGCOORD.xy),vec2(.25,.5625)));
		if(length(delta.xy*vec2(1.,.78))<.66+.54*threshold){discard;}
	}
	vec3 p=floor(pos*19.);
	float grain=fract(dot(p,vec3(.718,.312,.537))*.41+dot(p.xz,p.yx)*.031);
	ALBEDO=pow(COLOR.rgb,vec3(1.78))*(.83+.32*floor(grain*4.)/3.)*sky_shade(pos.xz,world_clock);
	if(COLOR.a<.8 && banner.a>0.){
		float value=dot(COLOR.rgb,vec3(.3,.55,.15));
		ALBEDO=mix(ALBEDO,banner.rgb*(.24+value*.9)*(.83+.28*grain)*sky_shade(pos.xz,world_clock),.88);
	}
	if(decay>0.){
		if(decay>=.99 && elevation>.24+grain*.48+crumbling*9.){discard;}
		ALBEDO*=1.-decay*(.38+.5*grain);
	}
	EMISSION=ALBEDO*.105;
	ROUGHNESS=1.;
}
