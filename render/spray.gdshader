shader_type spatial;
render_mode unshaded;
global uniform float world_clock;

void vertex(){
	float t=fract(world_clock/.82+INSTANCE_CUSTOM.x)*.82;
	vec3 velocity=vec3(INSTANCE_CUSTOM.y-.5,.8+2.4*INSTANCE_CUSTOM.z,.55+INSTANCE_CUSTOM.w);
	VERTEX*=mix(.4,1.45,INSTANCE_CUSTOM.w);
	VERTEX+=velocity*t-vec3(0.,3.5*t*t,0.);
}
void fragment(){
	ALBEDO=vec3(.66,.93,.88);
}
