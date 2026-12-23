shader_type canvas_item;
render_mode unshaded;
uniform vec3 tint;
uniform float flash;
void fragment(){
	COLOR=vec4(tint,flash);
}
