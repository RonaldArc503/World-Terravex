shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
global uniform float world_clock;
uniform sampler2D atlas:source_color,filter_nearest,repeat_disable;
uniform bool hide_trees=false;
#include "res://render/sky.gdshaderinc"
#include "res://render/domain.gdshaderinc"
#include "res://render/scorch.gdshaderinc"
varying vec3 tint;
void vertex(){
	vec3 base=MODEL_MATRIX[3].xyz;
	vec3 right=MAIN_CAM_INV_VIEW_MATRIX[0].xyz;
	vec3 up=normalize(mix(vec3(0.,1.,0.),MAIN_CAM_INV_VIEW_MATRIX[1].xyz,.63));
	vec3 offset=right*VERTEX.x*length(MODEL_MATRIX[0].xyz)+up*(VERTEX.y+.5)*length(MODEL_MATRIX[1].xyz);
	tint=canopy_domain(base.xz,COLOR.rgb*sky_shade(base.xz,world_clock));
	tint*=mix(vec3(1.),vec3(1.05,.67,.45),dry_leaves(base.xz));
	NORMAL=normalize(vec3((UV.x-.5)*.62,.86,(UV.y-.5)*.13)+MAIN_CAM_INV_VIEW_MATRIX[2].xyz*.25);
	float id=round(INSTANCE_CUSTOM.r);
	UV=(clamp(UV,vec2(.001),vec2(.999))+vec2(floor(id*.5),mod(id,2.)))/vec2(7.,2.);
	MODELVIEW_MATRIX=VIEW_MATRIX;
	VERTEX=base+offset;
	if(hide_trees){
		vec4 projected=PROJECTION_MATRIX*VIEW_MATRIX*vec4(base,1.);
		if(projected.y<.0 && abs(projected.x)<.23 && projected.y>-.65){VERTEX.y-=20.;}
	}
}
void fragment(){
	vec4 tex=texture(atlas,UV);
	if(tex.a<.5){discard;}
	ALBEDO=tex.rgb*tint;
	EMISSION=ALBEDO*.086;
	ROUGHNESS=1.;
}
