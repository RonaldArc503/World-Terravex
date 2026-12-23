shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
varying flat float progress;
varying flat float halo;
uniform float map_extent;
uniform sampler2D terrain_height:filter_linear,repeat_disable;
varying vec2 location;
void vertex(){
	vec3 at=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	location=at.xz;
	if(INSTANCE_CUSTOM.z>.5){
		float land=textureLod(terrain_height,location/(map_extent*2.+1.)+.5,0.).r;
		VERTEX.y+=land+.68-at.y;
	}
	progress=INSTANCE_CUSTOM.x;
	halo=INSTANCE_CUSTOM.y;
}

void fragment(){
	// Broken arcs on the ground. The outside edge follows the damage front.
	float grid=clamp(1./max(fwidth(UV.x),.001)*.46,40.,288.);
	if(halo==0. && max(abs(location.x),abs(location.y))>map_extent) discard;
	vec2 p=(floor(UV*grid)+.5)*2./grid-1.;
	float r=length(p);
	if(r<.69 || r>1.) discard;
	float a=atan(p.y,p.x);
	float split=.51*sin(9.*a+1.)+.32*sin(17.*a-2.)+.17*cos(35.*a);
	float tooth=sin(53.*a+2.)*.48+.52*sin(99.*a);
	float lead=r+.004*tooth+.009*split;
	float width=(.037+.014*split+.007*tooth)*(1.-smoothstep(.78,1.,progress));
	float stroke=.984-lead;
	float arc=sin(6.*a+1.)+.58*cos(21.*a)+.4*tooth;
	vec3 ink;
	if(halo>0.){
		// High, incandescent rim. It thins and separates into drifting arcs.
		float band=abs(r-.893+.008*split+.004*tooth);
		float thick=(.077+.015*split+.009*tooth)*halo;
		if(band>thick || arc<1.07-2.85*halo) discard;
		ink=band<thick*.46 ? vec3(1.,.985,.797) : vec3(1.,.764,.263);
		if(band>thick*.8) ink=vec3(.986,.465,.128);
	}else if(stroke>=0. && stroke<width && arc>-1.28+progress*.62){
		ink=stroke<.61*width ? vec3(1.,.96,.71) : vec3(1.,.67,.25);
	}else if(abs(stroke-.074-.035*split)<width*.27 && arc>.32){
		ink=vec3(1.,.83,.43);
	}else if(abs(stroke-.147+.043*split)<width*.23 && arc<-.58){
		ink=vec3(.93,.43,.145);
	}else discard;
	ALBEDO=pow(ink,vec3(2.2));
}
