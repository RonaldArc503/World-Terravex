shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
global uniform float world_clock;
varying float seed;
varying float fade;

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
	// A surface fire runs out of fuel. Tree and rooftop batches use zero.
	float fuel=INSTANCE_CUSTOM.g>0. ? smoothstep(0.,1.8,INSTANCE_CUSTOM.g-world_clock) : 1.;
	fade=fuel;
	VERTEX.y=(VERTEX.y+1.975)*INSTANCE_CUSTOM.r*(.3+.7*fuel);
	VERTEX.x*=clamp(INSTANCE_CUSTOM.r,.52,1.22)*fuel;
	seed=13.*rand2(MODEL_MATRIX[3].xz+MODEL_MATRIX[3].y);
	MODELVIEW_MATRIX=VIEW_MATRIX*mat4(vec4(MAIN_CAM_INV_VIEW_MATRIX[0].xyz,0.),
		vec4(MAIN_CAM_INV_VIEW_MATRIX[1].xyz,0.),vec4(MAIN_CAM_INV_VIEW_MATRIX[2].xyz,0.),MODEL_MATRIX[3]);
	MODELVIEW_MATRIX[3].z+=1.15;
}

void fragment(){
	vec2 q=floor(vec2(UV.x,1.-UV.y)*vec2(45.,72.))/vec2(45.,72.);
	float t=world_clock+seed;
	float y=q.y;
	float x=q.x-.5-.095*y*sin(9.*y-3.*t);
	float n=plume(vec2(7.*x+seed,6.*y-4.6*t));
	float small=plume(vec2(14.*x+seed,11.*y-6.*t));
	float heat=.73-abs(x)*1.48-y*1.25+(n-.5)*.63+(small-.5)*.32;
	float spark=fract(t*.66);
	float ember=length(vec2(x-.12*sin(t*4.+seed)*spark,y-.28-.59*spark));
	float drift=x-.17*y*y;
	float smoke=plume(vec2(drift*5.+seed,y*6.-t*1.75));
	float alpha=smoothstep(.19,.42,y)*(1.-smoothstep(.49,.98,y));
	alpha*=1.-smoothstep(.025,.27,abs(drift)+.21*(.5-smoke));
	vec3 col=mix(vec3(.146,.12,.106),vec3(.36,.312,.266),smoke);
	alpha*=.49;
	if(heat>.072 && y>.018+abs(x)*.16){
		col=mix(vec3(.93,.129,.014),vec3(1.,.54,.063),smoothstep(.11,.42,heat));
		if(heat>.47) col=vec3(1.,.815,.26);
		alpha=smoothstep(.072,.19,heat);
	} else if(ember<.019){
		col=vec3(1.,.54,.08);
		alpha=1.-spark;
	} else if(y>.44 && y<.9 && abs(drift)<.23 && rand2(floor(vec2((q.x-t*.034)*45.,(y-t*.32)*72.)))>.996){
		col=vec3(.46,.395,.33);
		alpha=.46;
	}
	ALBEDO=col;
	ALPHA=fade*alpha;
}
