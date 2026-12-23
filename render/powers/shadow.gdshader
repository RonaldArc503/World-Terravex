shader_type spatial;
render_mode unshaded, cull_disabled,depth_draw_never;
uniform float strength;
void fragment(){
	ALBEDO=vec3(.028,.011,.022);
	ALPHA=(1.-smoothstep(.19,.49,length(UV-.5)))*strength;
}
