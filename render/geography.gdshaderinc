// Vertex-aligned samples, also used by dry land and the spray at waterfalls.
// The active play area has one extra vertex on its positive outer edge.
uniform bool has_edits=false;
uniform sampler2D edit_map:hint_default_black,filter_linear,repeat_disable;
uniform float edit_stride=193.;
vec4 geography(vec2 xz){
	return textureLod(edit_map,xz/edit_stride+.5,0.);
}
