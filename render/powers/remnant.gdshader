shader_type spatial;
render_mode unshaded,cull_disabled;
uniform sampler2D atlas:source_color,filter_nearest,repeat_disable;
uniform float phase=0.;
uniform int cause=0;
uniform bool foliage=false;
uniform float offset=0.;
void fragment(){
	vec4 tex=texture(atlas,UV);
	if(tex.a<.5) discard;
	float grain=fract(sin(dot(floor(UV*vec2(24.,36.)),vec2(11.71,8.19))+offset)*4937.3);
	float edge=grain*.49+UV.y*.51;
	vec3 col=tex.rgb;
	if(cause==7){
		if(edge<phase) discard;
		col=mix(col,vec3(.18,1.,1.),1.-smoothstep(phase,phase+.19,edge));
	}else{
		if(phase>.67 && grain<(phase-.67)*3.04) discard;
		if(cause==1 || cause==5 || cause==6){
			float heat=smoothstep(0.,.08,phase)*(1.-smoothstep(.12,.32,phase));
			col=mix(col,vec3(1.,.23,.012),heat*(.27+.47*grain));
			col=mix(col,col*.16+vec3(.041,.019,.016),smoothstep(.18,.38,phase)*(foliage?1.:.32));
		}
		if(cause==3 && phase<.22) col=mix(col,vec3(.52,.87,1.),step(0.,sin(phase*96.)));
		if(cause==4) col=mix(col,vec3(.38,.21,.95),phase);
	}
	ALBEDO=col*1.25;
}
