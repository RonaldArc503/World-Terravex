shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;
global uniform float world_clock;
#include "res://render/geography.gdshaderinc"
uniform float darkness=0.;
uniform bool open_sea=false;
varying float glow;

void vertex(){
	float phase=float(INSTANCE_ID)*4.781;
	float t=world_clock*.92+phase;
	vec3 p=MODEL_MATRIX[3].xyz;
	if(open_sea && !has_edits) p.y=-300.;
	if(has_edits){
		vec4 bed=geography(p.xz);
		if(open_sea || bed.a>.08) p.y=bed.b>.02 ? -300. : bed.r+.73;
	}
	p+=vec3(cos(t*.88)*.63,.48+sin(t*1.45)*.27,sin(t*.63)*.76);
	glow=.14+.86*pow(.5+.5*sin(phase+world_clock*(1.65+fract(phase))),3.);
	MODELVIEW_MATRIX=VIEW_MATRIX;
	VERTEX=p+MAIN_CAM_INV_VIEW_MATRIX[0].xyz*VERTEX.x+MAIN_CAM_INV_VIEW_MATRIX[1].xyz*VERTEX.y;
}
void fragment(){
	vec2 uv=floor(UV*13.)-6.;
	float r=length(uv);
	float core=1.-step(1.2,r);
	ALBEDO=mix(vec3(.54,.86,.12),vec3(1.,.98,.49),core);
	ALPHA=darkness*glow*(core+.37*pow(max(0.,1.-r/6.),2.));
}
