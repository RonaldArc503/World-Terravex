shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled, depth_draw_never;
global uniform float world_clock;
uniform float rain=0.;
uniform float rain_time=0.;
varying vec3 pos;
#include "res://render/sky.gdshaderinc"
#include "res://render/world_rim.gdshaderinc"
uniform float extent=96.;
uniform sampler2D scene_depth:hint_depth_texture,filter_nearest,repeat_disable;
uniform vec2 drinking_spot=vec2(-500.);
float hash(vec2 p){
	vec3 a=fract(vec3(p.xyx)*vec3(.1031,.11369,.13787));
	a+=dot(a,a.yzx+19.19);
	return fract((a.x+a.y)*a.z);
}
float n(vec2 p){
	vec2 i=floor(p), t=fract(p);
	t=t*t*(3.-2.*t);
	return mix(mix(hash(i),hash(i+vec2(1,0)),t.x),mix(hash(i+vec2(0,1)),hash(i+1.),t.x),t.y);
}
void vertex(){pos=VERTEX;}
void fragment(){
	float t=world_clock;
	float speed=mix(.72,.085,COLOR.g)+UV.y*.28;
	float bank=abs(UV.x);
	float drop=UV.y;
	float spray=COLOR.r;
	vec2 p=floor(pos.xz*14.)/14.;
	vec2 flow=vec2(floor(UV.x*63.)/12., p.y-t*speed);
	float f=n(flow*vec2(2.2,1.54)+n(p*.72)*1.66);
	float g=n(p*vec2(1.6,3.3)+vec2(t*.28,-t*speed));
	float ripple=f*.53+g*.36+hash(p)*.11;
	float glimmer=floor(ripple*9.)/9.;
	vec3 deep=vec3(.042,.095,.172);
	vec3 pool=mix(deep,vec3(.135,.268,.339),.68*bank+glimmer*.2);
	pool+=vec3(.23,.24,.25)*(glimmer-.38);
	pool+=vec3(.125,.15,.18)*smoothstep(.645,.76,ripple);
	float depth=texture(scene_depth,SCREEN_UV).r;
	vec4 at_bottom=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,depth,1.);
	float thickness=max(0.,VERTEX.z-at_bottom.z/at_bottom.w);
	float edge=1.-step(.065+.24*g,thickness);
	edge=max(edge,step(.894+.046*g,bank));
	float curtain=n(vec2(floor(UV.x*72.)*.32,(pos.y+t*3.6)*1.4));
	float foam=max(edge,step(.72,spray*(.41+ripple)));
	foam=max(foam,step(.789,ripple)*.75);
	vec3 light=vec3(.62,.79,.84);
	pool=mix(pool,mix(vec3(.073,.245,.353),light,smoothstep(.19,.85,curtain)),drop);
	pool=mix(pool,light,foam*.94);
	float dist=length(p-drinking_spot);
	if(dist<1.25){
		float ring=step(.84,fract(dist*2.2-t*1.8))*(1.-dist/1.25);
		pool=mix(pool,light,ring*.8);
	}
	if(rain>.01 && drop<.2){
		vec2 cell=floor(pos.xz*1.08);
		float phase=rain_time*1.87+hash(cell);
		float age=fract(phase);
		vec2 seed=cell+floor(phase);
		vec2 point=.28+.44*vec2(hash(seed+2.),hash(seed+17.));
		float r=length(fract(pos.xz*1.08)-point);
		float ring=(1.-smoothstep(.012,.045,abs(r-.28*age)))*(1.-age);
		pool=mix(pool,light,ring*rain*.85);
	}
	pool*=sky_shade(pos.xz,t);
	ALBEDO=pool;
	EMISSION=pool*(.082+.16*foam+.055*drop);
	ALPHA=min(1.,mix(.48,.92,smoothstep(.0,1.34,thickness))+.56*max(foam,drop));
	float rim = world_rim(pos.xz, vec2(extent)-abs(pos.xz), 2. / (PROJECTION_MATRIX[1][1] * VIEWPORT_SIZE.y));
	ALBEDO *= 1. - rim;
	EMISSION = mix(EMISSION,vec3(.56,.88,.99),rim);
	ALPHA = max(ALPHA,rim);
	if(!FRONT_FACING){NORMAL=-NORMAL;}
}
