shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
global uniform float world_clock;
varying vec3 wp;
uniform float span=192.;
uniform bool overview=false;
#include "res://render/sky.gdshaderinc"
uniform sampler2D canopy:filter_linear,repeat_disable;
uniform sampler2D trunks:filter_linear,repeat_disable;
uniform sampler2D footpaths:filter_linear,repeat_disable;

float hash(vec2 p) {
	vec3 a=fract(vec3(p.xyx)*vec3(.1031,.11369,.13787));
	a+=dot(a,a.yzx+19.19);
	return fract((a.x+a.y)*a.z);
}
float noise2(vec2 p){
	vec2 i=floor(p), t=fract(p);
	t=t*t*(3.-2.*t);
	return mix(mix(hash(i),hash(i+vec2(1,0)),t.x),mix(hash(i+vec2(0,1)),hash(i+1.),t.x),t.y);
}
void vertex(){wp=VERTEX;}
void fragment(){
	vec2 p=floor(wp.xz*12.)/12.;
	float a=noise2(p*.47)*.52+noise2(p*1.7)*.25;
	a+=overview ? .115 : noise2(p*4.)*.13+hash(p)*.1;
	float grade=floor(a*9.)/9.;
	vec3 grass=mix(vec3(.078,.195,.067),vec3(.615,.433,.055),smoothstep(.22,.97,COLOR.r+a*.42-.16));
	grass=mix(grass,vec3(.34,.51,.056),smoothstep(.5,.79,a)*.86);
	grass*=.57+grade*.97;
	if(a>.765){grass+=vec3(.13,.11,.015);}
	vec2 q=floor(vec2(wp.x+wp.z*.56,wp.y)*12.)/12.;
	float r=overview ? a : noise2(q*vec2(3.0,.79))*.54+noise2(q*vec2(1.5,2.))*.34+hash(q)*.12;
	vec3 stone=mix(vec3(.142,.11,.128),vec3(.64,.51,.318),floor(r*6.)/6.);
	stone*=COLOR.b;
	stone=mix(stone,vec3(.42,.41,.12),step(.78,r)*.5);
	float ao=texture(canopy,wp.xz/span+.5).r;
	vec2 tc=(wp.xz+span*.5+.5)/span;
	vec3 surface=texture(footpaths,(p+span*.5+.5)/span).rgb;
	float traffic=surface.r;
	float path=smoothstep(.085,.49,traffic+(a-.54)*.35);
	grass=mix(grass,vec3(.465,.285,.122)*(.57+grade),path);
	// The blue channel is the built surface. Bare tracks remain earthen.
	if(surface.b>.035){
		float edge=smoothstep(.04,.45,surface.b+(a-.5)*.23);
		vec3 cobble=vec3(.49,.374,.242)*(.75+grade*.59);
		if(!overview){
			vec2 block=p*vec2(2.,3.);
			block.x+=mod(floor(block.y),2.)*.5;
			vec2 seams=abs(fract(block+.028)-.5);
			float joint=smoothstep(.34,.495,max(seams.x,seams.y));
			cobble*=.86+hash(floor(block))*.32-joint*.21;
		}
		grass=mix(grass,cobble,edge);
	}
	float shadow=texture(trunks,tc).r;
	vec2 step_uv=vec2(.768/span,0.);
	if(!overview){
		shadow+=.21*(texture(trunks,tc+step_uv).r+texture(trunks,tc-step_uv).r+
			texture(trunks,tc+step_uv.yx).r+texture(trunks,tc-step_uv.yx).r);
	}
	ao*=1.-min(1.,shadow);
	ALBEDO=mix(grass,stone,COLOR.g)*sky_shade(wp.xz,world_clock)*mix(.42,1.,ao);
	ROUGHNESS=1.;
	if(!FRONT_FACING){NORMAL=-NORMAL;}
}
