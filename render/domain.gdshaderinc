uniform sampler2D domain_before : source_color,filter_linear,repeat_disable;
uniform sampler2D domain_now : source_color,filter_linear,repeat_disable;
uniform float domain_width=1.;
uniform float domain_mix=1.;
uniform bool domain_fill=false;

// Colour the foliage lightly at its root. Character and resource materials
// do not opt in. Transparent black outside the frontier premultiplies RGB.
vec3 canopy_domain(vec2 position,vec3 col){
	if(!domain_fill) return col;
	vec2 uv=(position+.5)/domain_width+.5;
	vec4 mask=textureLod(domain_now,uv,0.);
	if(domain_mix<1.) mask=mix(textureLod(domain_before,uv,0.),mask,domain_mix);
	return col*(1.-.32*mask.a)+mask.rgb*.36;
}
