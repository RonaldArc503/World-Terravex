shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

global uniform float world_clock;
varying float seed;

float hash(vec2 p) {
	return fract(sin(dot(p,vec2(57.31,23.47)))*11457.62);
}

float plume(vec2 p) {
	vec2 cell=floor(p);
	vec2 f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(cell),hash(cell+vec2(1.,0.)),f.x),
		mix(hash(cell+vec2(0.,1.)),hash(cell+vec2(1.)),f.x),f.y);
}

void vertex(){
	// The base stays planted on the broken board as the camera rotates.
	seed=INSTANCE_CUSTOM.x;
	VERTEX.y+=3.25;
	MODELVIEW_MATRIX=VIEW_MATRIX*mat4(vec4(MAIN_CAM_INV_VIEW_MATRIX[0].xyz,0.),
		vec4(MAIN_CAM_INV_VIEW_MATRIX[1].xyz,0.),vec4(MAIN_CAM_INV_VIEW_MATRIX[2].xyz,0.),MODEL_MATRIX[3]);
	MODELVIEW_MATRIX[3].z+=.42;
}

void fragment(){
	vec2 cell=floor(vec2(UV.x,1.-UV.y)*vec2(44.,72.));
	vec2 q=(cell+.5)/vec2(44.,72.);
	float t=floor(world_clock*14.)/14.+seed;
	float y=q.y;
	float drift=q.x-.5-.17*y*y-.053*y*sin(7.*y-t*2.9);
	float large=plume(vec2(7.*drift+seed,7.*y-t*3.5));
	float detail=plume(vec2(14.*drift+seed,10.*y-t*5.1));
	float smoke=plume(vec2(5.5*drift+seed,6.5*y-t*1.88));
	float curl=abs(drift)+.19*(.51-smoke)+.07*(.49-detail);
	vec3 col=vec3(0.);
	float alpha=0.;
	if(y>.13 && curl<.105+.18*y && y<.83+.17*large){
		col=smoke>.62 ? vec3(.129,.102,.114) : vec3(.23,.196,.188);
		if(smoke<.36) col=vec3(.38,.32,.29);
		alpha=(curl<.15 ? .79 : .49)*smoothstep(.12,.31,y)*(1.-smoothstep(.48,.97,y));
	}
	// Three tongues rise from the centre and both rails. Distinct colour
	// steps keep their silhouette readable against blue water at map scale.
	float x=drift+.095*y*sin(14.*y-6.*t);
	float edge=min(abs(x),abs(abs(x)-.131)+.037+y*.22);
	float heat=.82-2.9*edge-1.77*y+.57*(large-.5)+.39*(detail-.5);
	if(heat>.03 && y>.012+abs(x)*.09){
		col=vec3(.94,.057,.009);
		if(heat>.14) col=vec3(1.,.225,.012);
		if(heat>.26) col=vec3(1.,.505,.022);
		if(heat>.38) col=vec3(1.,.785,.083);
		if(heat>.49) col=vec3(1.,.965,.527);
		alpha=1.;
	}
	for(int i=0;i<8;i++){
		float n=float(i);
		float age=fract(t*(.49+n*.031)+n*.307);
		float trail=.23+age*(.47+.035*n);
		float offset=.248*sin(2.5*n+seed)+.052*sin(t*6.1+n+.5*age)+age*.07;
		vec2 d=abs(vec2(drift-offset,y-trail));
		if(d.x<.017 && d.y<.025-.013*age){
			col=age<.54 ? vec3(1.,.92,.35) : vec3(1.,.37,.033);
			alpha=1.-smoothstep(.65,1.,age);
		}
	}
	ALBEDO=col;
	ALPHA=alpha;
}
