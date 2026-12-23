shader_type spatial;
render_mode cull_disabled, depth_draw_never, specular_disabled;
global uniform float world_clock;
#include "res://render/sky.gdshaderinc"
#include "res://render/geography.gdshaderinc"
varying vec3 pos;
void vertex(){ pos=VERTEX; }
void fragment(){
	if(has_edits && geography(pos.xz).a>.05) discard;
	float x=floor(UV.x*13.)/13.;
	float t=world_clock*1.48+COLOR.r*5.;
	float flow=UV.y-t;
	float split=sin(x*13.+sin(flow*4.))+sin(x*37.+flow*9.)*.4;
	float line=smoothstep(-.3,1.13,split+sin(24.*flow+x*3.)*.41);
	float band=smoothstep(.0,.18,x)*(1.-smoothstep(.72,1.,x));
	float ends=smoothstep(0.,.15,UV.y)*(1.-smoothstep(.83,1.,UV.y));
	vec3 col=mix(vec3(.21,.42,.55),vec3(.71,.85,.88),line);
	ALBEDO=col*sky_shade(pos.xz,world_clock);
	EMISSION=ALBEDO*.21;
	ALPHA=ends*band*(.29+line*.56);
	if(!FRONT_FACING){NORMAL=-NORMAL;}
}
