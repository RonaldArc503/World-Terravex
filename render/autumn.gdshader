shader_type spatial;
render_mode cull_disabled, specular_disabled;
global uniform float world_clock;
varying vec3 leaf;
void vertex(){
	vec3 root=MODEL_MATRIX[3].xyz;
	float phase=fract(dot(root.xz,vec2(.754878,.56984)));
	float t=fract(phase+world_clock/(13.+phase*8.))*5.;
	float scale=step(t,1.)*sin(3.14159*t);
	float angle=t*13.+phase*34.;
	vec3 pos=root+vec3(.9*t+.41*sin(angle),length(MODEL_MATRIX[1].xyz)*(.69-.65*t),.48*cos(angle*.55));
	leaf=mix(vec3(.21,.27,.062),vec3(.52,.257,.06),step(6.,INSTANCE_CUSTOM.x)*step(INSTANCE_CUSTOM.x,9.));
	MODELVIEW_MATRIX=VIEW_MATRIX;
	VERTEX=pos+scale*(MAIN_CAM_INV_VIEW_MATRIX[0].xyz*VERTEX.x*.12+MAIN_CAM_INV_VIEW_MATRIX[1].xyz*(VERTEX.y*.069+VERTEX.x*.1*cos(angle)));
	NORMAL=vec3(0.,1.,0.);
}
void fragment(){ ALBEDO=leaf; }
