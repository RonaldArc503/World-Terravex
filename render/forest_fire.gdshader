shader_type spatial;
render_mode unshaded, cull_disabled;
global uniform float world_clock;
varying float seed;

float rand2(vec2 p) {
	return fract(sin(dot(p,vec2(37.237,71.179)))*8192.68);
}

float plume(vec2 uv) {
	vec2 p=floor(uv);
	vec2 f=fract(uv);
	f=f*f*(3.-2.*f);
	return mix(mix(rand2(p),rand2(p+vec2(1.,0.)),f.x),
		mix(rand2(p+vec2(0.,1.)),rand2(p+vec2(1.)),f.x),f.y);
}

void vertex(){
	VERTEX.y=(VERTEX.y+1.975)*INSTANCE_CUSTOM.r;
	VERTEX.x*=clamp(INSTANCE_CUSTOM.r,.52,1.22);
	seed=13.*rand2(MODEL_MATRIX[3].xz+MODEL_MATRIX[3].y);
	MODELVIEW_MATRIX=VIEW_MATRIX*mat4(vec4(MAIN_CAM_INV_VIEW_MATRIX[0].xyz,0.),
		vec4(MAIN_CAM_INV_VIEW_MATRIX[1].xyz,0.),vec4(MAIN_CAM_INV_VIEW_MATRIX[2].xyz,0.),MODEL_MATRIX[3]);
	MODELVIEW_MATRIX[3].z+=1.15;
}

void fragment(){
	vec2 q=floor(vec2(UV.x,1.-UV.y)*vec2(45.,72.))/vec2(45.,72.);
	float t=floor(world_clock*14.)/14.+seed;
	float y=q.y;
	float x=q.x-.5-.095*y*sin(9.*y-3.*t);
	float n=plume(vec2(7.*x+seed,6.*y-4.6*t));
	float small=plume(vec2(14.*x+seed,11.*y-6.*t));
	float heat=.73-abs(x)*1.48-y*1.25+(n-.5)*.63+(small-.5)*.32;
	float ember=rand2(floor(vec2(q.x*45.,(y-t*.42)*72.)));
	vec3 fire=vec3(1.,.085,.008);
	if(y<.022+abs(x)*.21*(1.+small)) discard;
	if(heat<.08){
		if(ember>.992 && y>.28 && abs(x)<.31){
			fire=vec3(1.,.53,.06);
		} else {
			float smoke=plume(vec2(x*5.+seed,y*7.-t*1.85));
			if(y<.3 || smoke-abs(x)*1.25-y*.59<.23 || y>.95) discard;
			ALBEDO=mix(vec3(.105,.066,.061),vec3(.34,.286,.24),floor(smoke*5.)*.2);
			EMISSION=vec3(0.);
		}
	}
	if(heat>=.08 || (ember>.992 && y>.28 && abs(x)<.31)){
		if(heat>.47) fire=vec3(1.,.9,.31);
		else if(heat>.32) fire=vec3(1.,.53,.035);
		else if(heat>.18) fire=vec3(1.,.23,.008);
		ALBEDO=fire;
		EMISSION=fire*.46;
	}
}
