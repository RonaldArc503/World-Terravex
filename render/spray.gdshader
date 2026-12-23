shader_type spatial;
render_mode cull_disabled, depth_draw_never, specular_disabled;
global uniform float world_clock;
#include "res://render/geography.gdshaderinc"
varying float mist;
varying float density;
void vertex(){
	mist=INSTANCE_CUSTOM.w;
	float cycle=mix(.77,1.83,mist);
	float t=fract(world_clock/cycle+INSTANCE_CUSTOM.x);
	float v=t*cycle;
	vec3 vel=vec3(INSTANCE_CUSTOM.y-.5,.96+1.88*INSTANCE_CUSTOM.z,.92+INSTANCE_CUSTOM.y*.5);
	vec3 drift=mix(vel*v-vec3(0.,3.5*v*v,0.),vec3(.52*t,.92*t,.7*t),mist);
	float size=mix(.034+.042*INSTANCE_CUSTOM.z,1.24+t*1.2,mist);
	density=sin(3.14159*t)*mix(.86,.16,mist);
	if(has_edits && geography(MODEL_MATRIX[3].xz).a>.05) density=0.;
	MODELVIEW_MATRIX=VIEW_MATRIX*mat4(vec4(MAIN_CAM_INV_VIEW_MATRIX[0].xyz,0.),
		vec4(MAIN_CAM_INV_VIEW_MATRIX[1].xyz,0.),vec4(MAIN_CAM_INV_VIEW_MATRIX[2].xyz,0.),MODEL_MATRIX[3]+vec4(drift,0.));
	VERTEX*=size;
}
void fragment(){
	float a=1.-smoothstep(.04,.5,length(UV-.5));
	ALPHA=density*mix(1.,a,mist);
	ALBEDO=vec3(.69,.87,.92);
	EMISSION=ALBEDO*.21;
}
