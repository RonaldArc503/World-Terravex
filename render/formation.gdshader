shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
global uniform float world_clock;
uniform sampler2D sheet : source_color, filter_nearest, repeat_disable;
uniform sampler2D dyes : source_color, filter_nearest, repeat_disable;
#include "res://render/sky.gdshaderinc"
varying flat vec3 shade;
varying flat int coat;
varying flat float impact;
varying flat ivec2 origin;

void vertex(){
	// The same ground anchor, pose deformation, lighting and depth as leaves.gdshader.
	vec3 right=MAIN_CAM_INV_VIEW_MATRIX[0].xyz;
	vec3 up=normalize(mix(vec3(0.,1.,0.),MAIN_CAM_INV_VIEW_MATRIX[1].xyz,.63));
	vec3 base=MODEL_MATRIX[3].xyz;
	int code=int(INSTANCE_CUSTOM.x);
	int tile=code/12;
	origin=ivec2(tile%64,tile/64)*32;
	coat=(code/2)%6;
	if((code%2)!=0){UV.x=1.-UV.x;}
	float lean=INSTANCE_CUSTOM.y;
	float fall=INSTANCE_CUSTOM.z;
	impact=INSTANCE_CUSTOM.w;
	shade=sky_shade(base.xz,world_clock);
	float h=length(MODEL_MATRIX[1].xyz);
	vec3 offset=(right*VERTEX.x+up*(VERTEX.y+.5))*h;
	offset+=right*lean*(1.-UV.y)*h;
	if(fall>0.){offset=mix(offset,right*(VERTEX.y+.5)*h*.75+up*(VERTEX.x+.5)*h*.35,fall);}
	MODELVIEW_MATRIX=VIEW_MATRIX;
	VERTEX=base+offset;
	if(dot(INV_VIEW_MATRIX[2].xyz,MAIN_CAM_INV_VIEW_MATRIX[2].xyz)>.9999){
		VERTEX+=MAIN_CAM_INV_VIEW_MATRIX[2].xyz*COLOR.a*2.4;
	}
	NORMAL=normalize(vec3((UV.x-.5)*.62,.86,(UV.y-.5)*.13)+MAIN_CAM_INV_VIEW_MATRIX[2].xyz*.25);
}
void fragment(){
	vec4 tex=texelFetch(sheet,origin+clamp(ivec2(UV*32.),ivec2(0),ivec2(31)),0);
	int ink=int(round(tex.a*255.));
	if(ink==0){discard;}
	if(ink==7){tex.rgb=COLOR.rgb;}
	else if(ink<=6){tex.rgb=texelFetch(dyes,ivec2(ink-1,coat),0).rgb;}
	ALBEDO=tex.rgb*shade;
	if(impact>0.){
		float light=dot(ALBEDO,vec3(.3,.6,.1));
		ALBEDO=mix(ALBEDO,vec3(.085+light*1.45,.008+light*.055,.006+light*.035),impact);
	}
	EMISSION=ALBEDO*(.086+impact*.6);
	ROUGHNESS=1.;
}
