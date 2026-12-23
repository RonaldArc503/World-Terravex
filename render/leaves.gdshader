shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
global uniform float world_clock;
global uniform float resident_blend;
uniform sampler2D atlas:source_color,filter_nearest_mipmap,repeat_disable;
uniform float sway=.05;
uniform sampler2D plots:filter_nearest,repeat_disable;
uniform float opening=0.;
#include "res://render/scorch.gdshaderinc"
#include "res://render/geography.gdshaderinc"
uniform sampler2D edit_tint:filter_linear,repeat_disable;
varying float arid;
uniform float land_span=0.;
uniform bool cratered=false;
uniform sampler2D crater_map:filter_linear,repeat_disable;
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
	if(residents) base+=INSTANCE_CUSTOM.gba*resident_blend;
	float growth=1.;
	arid=dry_leaves(base.xz);
	if(land_span>0.){
		bool planted=INSTANCE_CUSTOM.y>.5;
		if(has_edits){
			vec4 sample_bed=geography(base.xz);
			if(planted){
				float stone=textureLod(edit_tint,base.xz/edit_stride+.5,0.).g;
				if(sample_bed.a<.36 || sample_bed.b>.025 || stone>.24) base.y-=300.;
				else {
					base.y=sample_bed.r-.045;
					if(cratered) base.y-=textureLod(crater_map,base.xz/(land_span+1.)+.5,0.).r;
				}
			}else if(sample_bed.a>.015) base.y-=300.;
		}
		if(!planted && cratered && textureLod(crater_map,base.xz/(land_span+1.)+.5,0.).a>.2) base.y-=300.;
		vec2 ground_uv=(base.xz+.5)/land_span+.5;
		vec2 burn_uv=cratered ? clamp(ground_uv,vec2(8.5/land_span),vec2(1.-8.5/land_span)) : ground_uv;
		vec2 scar=textureLod(burn_map,burn_uv,0.).rg;
		float seed=fract(dot(base.xz,vec2(1.31,3.97)));
		float limit=INSTANCE_CUSTOM.x<4. ? .32 : .61;
		float sprout=limit+.19*seed;
		growth=1.-smoothstep(sprout-.25,sprout,scar.r);
		arid=smoothstep(.08,.51,scar.r);
		if(scar.g<.18) growth=max(growth,(1.-smoothstep(.0,.18,scar.g))*step(.22,seed));
		vec4 lot=textureLod(plots,ground_uv,0.);
		if(lot.g>.5 || (lot.b>.46 && lot.a==0.) || growth<.01){base.y-=300.;}
	}
	if(reverse || (residents && INSTANCE_CUSTOM.r<0.)){ UV.x=1.-UV.x; }
	shade=canopy_domain(base.xz,sky_shade(base.xz,world_clock));
	float w=length(MODEL_MATRIX[0].xyz);
	float h=length(MODEL_MATRIX[1].xyz);
	// Only the upper body expands, with the base anchored at ground level.
	float phase=residents?abs(INSTANCE_CUSTOM.r)-2.:breath;
	if(phase>=0.){ h*=1.+.008*sin(world_clock*2.34+phase); }
	vec3 offset=right*VERTEX.x*w+up*(VERTEX.y+.5)*h;
	offset+=right*lean*(1.-UV.y)*h;
	if(fall>0.){offset=mix(offset,right*(VERTEX.y+.5)*h*.75+up*(VERTEX.x+.5)*w*.35,fall);}
	if(land_span==0. || INSTANCE_CUSTOM.x<10.5){
		offset.x+=sin(world_clock*1.64+base.x*.78+base.z*.51)*sway*(1.-UV.y)*(1.-UV.y);
	}
	if(fauna){
		if(INSTANCE_CUSTOM.r>.5){UV.x=1.-UV.x;}
		offset.y+=abs(sin(world_clock*9.+INSTANCE_CUSTOM.g*25.))*.087*INSTANCE_CUSTOM.b;
	}
	MODELVIEW_MATRIX=VIEW_MATRIX;
	// Keep the formation readable in front of the yard's weapons rack.
	VERTEX=base+offset*growth;
	if(front>0. && dot(INV_VIEW_MATRIX[2].xyz,MAIN_CAM_INV_VIEW_MATRIX[2].xyz)>.9999){
		VERTEX+=MAIN_CAM_INV_VIEW_MATRIX[2].xyz*front*2.4;
	}
	to_animal=(VERTEX-tracked)*mat3(MAIN_CAM_INV_VIEW_MATRIX);
	NORMAL=normalize(vec3((UV.x-.5)*.62,.86,(UV.y-.5)*.13)+MAIN_CAM_INV_VIEW_MATRIX[2].xyz*.25);
	if(land_span>0.){
		float id=round(INSTANCE_CUSTOM.x);
		UV=(vec2(mod(id,4.),floor(id/4.))+(UV*vec2(38.,30.)+1.)/vec2(40.,32.))/vec2(4.,3.);
	}
	if(hide_trees && h>2.0){
		vec4 projected=PROJECTION_MATRIX*inverse(MAIN_CAM_INV_VIEW_MATRIX)*vec4(base,1.);
		if(projected.y<.0 && abs(projected.x)<.23 && projected.y>-.65){VERTEX.y-=20.;}
	}
}
void fragment(){
	vec4 tex=texture(atlas,UV);
	if(tex.a>.49 && tex.a<1.) tex.rgb/=tex.a;
	if(tex.a<.5){discard;}
	if(to_animal.z>0.0 && tracked.y>-90.){
		float d=length(to_animal.xy*vec2(.72,.93));
		float threshold=fract(dot(floor(FRAGCOORD.xy),vec2(.25,.5625)));
		if(d<.64+opening+.74*threshold){discard;}
	}
	if(orchard && fruit_count>0. && fwidth(UV.y)<.029){
		vec2 places[5]=vec2[5](vec2(29,51),vec2(51,35),vec2(46,60),vec2(32,26),vec2(60,48));
		vec2 pixel=floor(UV*vec2(80.,104.));
		for (int i=0;i<5;i++){
			if(float(i)>=fruit_count){break;}
			vec2 d=pixel-places[i];
			float r=dot(d,d);
			if(r<9.){
				tex.rgb=mix(tex.rgb,fruit_color*(d.y>0.?.54:1.),r>6.?.52:.97);
				if(d.y==-1. && d.x==-1.) tex.rgb+=vec3(.12,.069,.023);
			}
			if(d.y==-3. && abs(d.x)<1.5) tex.rgb*=.54;
		}
	}
	float value=dot(tex.rgb,vec3(.3,.58,.12));
	tex.rgb=mix(tex.rgb,vec3(1.17,.89,.55)*value,arid*.83);
	ALBEDO=tex.rgb*COLOR.rgb*shade;
	if(impact>0.){
		float light=dot(ALBEDO,vec3(.3,.6,.1));
		ALBEDO=mix(ALBEDO,vec3(.085+light*1.45,.008+light*.055,.006+light*.035),impact);
	}
	EMISSION=ALBEDO*(.086+impact*.6);
	ROUGHNESS=1.;
}
