uniform sampler2D brush_map:hint_default_black,filter_nearest,repeat_disable;
uniform bool brush_enabled=false;

// Sample the exact CPU mask on the geometry already visible at this pixel.
// Leave the world and its depth buffer untouched when the brush disappears.
vec3 brush_tint(vec2 brush_position,float size,vec3 tint){
	if(!brush_enabled) return tint;
	vec2 index=brush_position+size*.5;
	vec2 uv=(floor(index)+.5)/size;
	float weight=texture(brush_map,uv).r;
	if(weight<.001) return tint;
	vec2 cell=fract(index)-.5;
	vec2 px=clamp(fwidth(index)*1.4,vec2(.05),vec2(.45));
	vec2 near_edge=step(vec2(.5)-px,abs(cell));
	float left=texture(brush_map,uv+vec2(sign(cell.x)/size,0.)).r;
	float top=texture(brush_map,uv+vec2(0.,sign(cell.y)/size)).r;
	float outline=max(near_edge.x*step(left,.001),near_edge.y*step(top,.001));
	float luma=dot(tint,vec3(.24,.62,.14));
	vec3 grey=vec3(.32,.35,.36)+luma*.29;
	return mix(mix(tint,grey,.22+.25*weight),vec3(.77,.82,.8),.79*outline);
}
