shader_type spatial;
render_mode unshaded, cull_disabled;
global uniform float world_clock;

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
		vec4(MAIN_CAM_INV_VIEW_MATRIX[0].xyz, 0.0),
		vec4(MAIN_CAM_INV_VIEW_MATRIX[1].xyz, 0.0),
		vec4(MAIN_CAM_INV_VIEW_MATRIX[2].xyz, 0.0),
		MODEL_MATRIX[3]);
}

void fragment() {
	vec2 p=floor((vec2(UV.x,1.-UV.y)-vec2(.5,0.))*vec2(20.,26.));
	float t=floor(world_clock*10.)*.1;
	float tongue=sin(p.y*.54-t*7.)*p.y*.099;
	float height=13.+sin(p.x*1.32+t*8.)*3.+sin(t*13.)*2.;
	float edge=abs(p.x+tongue)+p.y*6./height;
	vec3 tint=vec3(1.,.148,.012);
	if(edge>6. || p.y<1.) {
		float spark=mod(p.y-12.*t,9.);
		if(p.y<9. || spark>=1. || abs(p.x-round(4.*sin(p.y*.85+t)))>.5) discard;
		tint=vec3(1.,.62,.14);
	} else if(edge<3.6) tint=vec3(1.,.85,.23);
	else if(edge<5.) tint=vec3(1.,.43,.014);
	ALBEDO=tint;
	EMISSION=tint*.78;
}
