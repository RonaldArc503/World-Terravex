shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
global uniform float world_clock;
uniform sampler2D atlas:source_color,filter_nearest,repeat_disable;
uniform float sway=.05;
uniform sampler2D plots:filter_nearest,repeat_disable;
uniform float opening=0.;
uniform float land_span=0.;
uniform bool fauna=false;
uniform bool residents=false;
uniform bool reverse=false;
uniform float impact=0.;
uniform float breath=-1.;
uniform float lean=0.;
uniform float fall=0.;
uniform float front=0.;
uniform bool orchard=false;
uniform vec3 tracked=vec3(0.,-100.,0.);
varying vec3 to_animal;
uniform vec3 fruit_color:source_color;
varying flat float fruit_count;
uniform bool hide_trees=false;
#include "res://render/sky.gdshaderinc"
#include "res://render/domain.gdshaderinc"
varying vec3 shade;
void vertex(){
	fruit_count=round(INSTANCE_CUSTOM.r*5.);
	vec3 right=MAIN_CAM_INV_VIEW_MATRIX[0].xyz;
	vec3 up=normalize(mix(vec3(0.,1.,0.),MAIN_CAM_INV_VIEW_MATRIX[1].xyz,.63));
	vec3 base=MODEL_MATRIX[3].xyz;
	if(land_span>0. && textureLod(plots,(base.xz+.5)/land_span+.5,0.).g>.5){base.y-=300.;}
	if(reverse || (residents && INSTANCE_CUSTOM.r>.5)){ UV.x=1.-UV.x; }
	shade=canopy_domain(base.xz,sky_shade(base.xz,world_clock));
	float w=length(MODEL_MATRIX[0].xyz);
	float h=length(MODEL_MATRIX[1].xyz);
	// Only the upper body expands, with the base anchored at ground level.
	float phase=residents?INSTANCE_CUSTOM.g:breath;
	if(phase>=0.){ h*=1.+.008*sin(world_clock*2.34+phase); }
	vec3 offset=right*VERTEX.x*w+up*(VERTEX.y+.5)*h;
	offset+=right*lean*(1.-UV.y)*h;
	if(fall>0.){offset=mix(offset,right*(VERTEX.y+.5)*h*.75+up*(VERTEX.x+.5)*w*.35,fall);}
	offset.x+=sin(world_clock*1.64+base.x*.78+base.z*.51)*sway*(1.-UV.y)*(1.-UV.y);
	if(fauna){
		if(INSTANCE_CUSTOM.r>.5){UV.x=1.-UV.x;}
		offset.y+=abs(sin(world_clock*9.+INSTANCE_CUSTOM.g*25.))*.087*INSTANCE_CUSTOM.b;
	}
	MODELVIEW_MATRIX=VIEW_MATRIX;
	// Keep the formation readable in front of the yard's weapons rack.
	VERTEX=base+offset;
	if(front>0. && dot(INV_VIEW_MATRIX[2].xyz,MAIN_CAM_INV_VIEW_MATRIX[2].xyz)>.9999){
		VERTEX+=MAIN_CAM_INV_VIEW_MATRIX[2].xyz*front*2.4;
	}
	to_animal=(VERTEX-tracked)*mat3(MAIN_CAM_INV_VIEW_MATRIX);
	NORMAL=normalize(vec3((UV.x-.5)*.62,.86,(UV.y-.5)*.13)+MAIN_CAM_INV_VIEW_MATRIX[2].xyz*.25);
	if(hide_trees && h>2.0){
		vec4 projected=PROJECTION_MATRIX*inverse(MAIN_CAM_INV_VIEW_MATRIX)*vec4(base,1.);
		if(projected.y<.0 && abs(projected.x)<.23 && projected.y>-.65){VERTEX.y-=20.;}
	}
}
void fragment(){
	vec4 tex=texture(atlas,UV);
	if(tex.a<.5){discard;}
	if(to_animal.z>0.0 && tracked.y>-90.){
		float d=length(to_animal.xy*vec2(.72,.93));
		float threshold=fract(dot(floor(FRAGCOORD.xy),vec2(.25,.5625)));
		if(d<.64+opening+.74*threshold){discard;}
	}
	if(orchard && fruit_count>0.){
		vec2 places[5]=vec2[5](vec2(29,51),vec2(51,35),vec2(46,60),vec2(32,26),vec2(60,48));
		vec2 pixel=floor(UV*vec2(80.,104.));
		for (int i=0;i<5;i++){
			if(float(i)>=fruit_count){break;}
			vec2 d=pixel-places[i];
			float r=dot(d,d);
			if(r<12.){tex.rgb=r>6.?vec3(.12,.04,.033):fruit_color*(d.y>0.?.67:1.);}
			if(d.y==-1. && d.x==-1.){tex.rgb=vec3(1.,.78,.38);}
		}
	}
	ALBEDO=tex.rgb*COLOR.rgb*shade;
	if(impact>0.){
		float light=dot(ALBEDO,vec3(.3,.6,.1));
		ALBEDO=mix(ALBEDO,vec3(.085+light*1.45,.008+light*.055,.006+light*.035),impact);
	}
	EMISSION=ALBEDO*(.086+impact*.6);
	ROUGHNESS=1.;
}
