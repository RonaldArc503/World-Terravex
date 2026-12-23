shader_type spatial;
render_mode unshaded, cull_disabled;
varying vec3 local;
void vertex(){local=VERTEX;}
void fragment(){
	float facet = clamp(.67+.36*dot(NORMAL,normalize(vec3(-.6,1.,.4))),.3,1.);
	vec2 p=floor(FRAGCOORD.xy);
	float noise=fract(52.982*fract(dot(p,vec2(.06711,.005837))));
	vec3 texel=floor(local*8.);
	float grain=fract(dot(texel,vec3(.131,.629,.731)));
	float shade=floor((facet+.23*grain+.07*noise)*5.)/5.;
	ALBEDO=COLOR.rgb*mix(shade,.82+floor(grain*3.)*.09,COLOR.a);
	EMISSION=COLOR.rgb*COLOR.a*COLOR.a*(.1+.26*grain);
}
