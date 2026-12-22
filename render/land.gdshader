shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
global uniform float world_clock;
uniform float rain=0.;
varying vec3 wp;
uniform float span=192.;
uniform bool overview=false;
#include "res://render/sky.gdshaderinc"
#include "res://render/world_rim.gdshaderinc"
uniform sampler2D canopy:filter_linear,repeat_disable;
uniform sampler2D trunks:filter_linear,repeat_disable;
uniform sampler2D footpaths:filter_linear,repeat_disable;

#include "res://render/domain.gdshaderinc"
uniform bool domain_lines=false;
uniform int relation_mode=0;
uniform float relation_pulse=0.;
uniform vec4 ally_mark : source_color = vec4(0.333333,0.85098,1.,1.);
uniform vec4 enemy_mark : source_color = vec4(1.,0.22353,0.22745,1.);
uniform vec4 crown_mark : source_color = vec4(1.,0.87451,0.51373,1.);

// Filtered coverage gives a continuous isoline on the actual terrain.
// Equal-coloured provinces have no internal edge, even at a triple point.
vec4 province(sampler2D stamp,vec2 uv,float scale){
	vec2 d=vec2(scale/domain_width,0.);
	vec4 l=texture(stamp,uv-d);
	vec4 r=texture(stamp,uv+d);
	vec4 t=texture(stamp,uv-d.yx);
	vec4 b=texture(stamp,uv+d.yx);
	vec4 m=(l+r+t+b)*.25;
	vec3 ink=m.rgb/max(m.a,.001);
	float coverage=smoothstep(.42,.58,m.a);
	float rim=0.;
	float stroke=0.;
	if(domain_lines){
		float coast=1.-smoothstep(.04,.225,abs(m.a-.5));
		stroke=(1.-smoothstep(.19,.36,abs(m.a-.5)))*.56;
		float divide=max(length(l.rgb*r.a-r.rgb*l.a),length(t.rgb*b.a-b.rgb*t.a));
		rim=max(coast,smoothstep(.14,.53,divide));
		stroke=max(stroke,smoothstep(.055,.17,divide)*.64);
	}
	float alpha=domain_fill ? .40*coverage : 0.;
	if(relation_mode!=0 && domain_fill){
		vec3 accent=relation_mode==1 ? ally_mark.rgb : enemy_mark.rgb;
		if(distance(ink,accent)<.065) alpha=(.55+.32*relation_pulse)*coverage;
		if(relation_mode==2 && distance(ink,crown_mark.rgb)<.065){
			float edge=max(max(distance(l.rgb,m.rgb),distance(r.rgb,m.rgb)),max(distance(t.rgb,m.rgb),distance(b.rgb,m.rgb)));
			rim=max(rim,smoothstep(.03,.30,edge));
			alpha=.46*coverage;
		}
	}
	vec3 tint=ink*ink*.62+ink*.38;
	return vec4(mix(tint*alpha*(1.-stroke),tint*.89,rim),mix(max(stroke,alpha),.95,rim));
}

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
	ALBEDO*=mix(vec3(1.),vec3(.78,.85,.96),rain);
	if(domain_fill || domain_lines){
		vec2 uv=(wp.xz+vec2(.5)+(a-.5)*.26)/domain_width+.5;
		float scale=clamp(length(fwidth(wp.xz))*.98,.56,1.05);
		vec4 layer=province(domain_now,uv,scale);
		if(domain_mix<1.) layer=mix(province(domain_before,uv,scale),layer,domain_mix);
		float light=dot(ALBEDO,vec3(.28,.57,.15));
		ALBEDO=ALBEDO*(1.-layer.a)+layer.rgb*(.36+light*1.5);
		EMISSION=layer.rgb*.205;
	}
	vec2 inset = vec2(span*.5) - abs(wp.xz);
	if (UV.y > .5) inset.x = UV.x;
	float rim = world_rim(wp.xz, inset, 2. / (PROJECTION_MATRIX[1][1] * VIEWPORT_SIZE.y));
	ALBEDO *= 1. - rim;
	EMISSION = mix(EMISSION,vec3(.56,.88,.99),rim);
	ROUGHNESS=1.;
	if(!FRONT_FACING){NORMAL=-NORMAL;}
}
