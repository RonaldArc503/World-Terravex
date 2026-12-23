shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;

// The cards occupy real world positions and write depth. Cutouts keep a
// single colour at each pixel even where many lobes overlap.
varying flat vec4 frame;
void vertex(){
	frame=INSTANCE_CUSTOM;
	vec2 size=vec2(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz));
	vec2 offset=VERTEX.xy*size;
	if(frame.x==1.0){
		float a=frame.w;
		offset=mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)))*offset;
	}
	MODELVIEW_MATRIX=VIEW_MATRIX*mat4(vec4(MAIN_CAM_INV_VIEW_MATRIX[0].xyz,0.),
		vec4(MAIN_CAM_INV_VIEW_MATRIX[1].xyz,0.),vec4(MAIN_CAM_INV_VIEW_MATRIX[2].xyz,0.),MODEL_MATRIX[3]);
	VERTEX.xy=offset;
}

float hash(vec2 p){
	vec3 q=fract(p.xyx*vec3(.1031,.103,.0973));
	q+=dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
float field(vec2 p){
	vec2 i=floor(p);
	vec2 w=smoothstep(vec2(0.),vec2(1.),fract(p));
	return mix(mix(hash(i),hash(i+vec2(1,0)),w.x),mix(hash(i+vec2(0,1)),hash(i+1.),w.x),w.y);
}

// Fixed palette in sRGB. Flame and smoke share the dark red transition.
vec3 fire(float v){
	if(v<.06) return vec3(.39,.182,.207);
	if(v<.20) return vec3(.72,.235,.169);
	if(v<.37) return vec3(.959,.355,.125);
	if(v<.54) return vec3(1.,.568,.124);
	if(v<.73) return vec3(1.,.754,.193);
	if(v<.91) return vec3(1.,.903,.408);
	return vec3(1.,.98,.8);
}
vec3 ash(float v){
	if(v<.09) return vec3(.174,.163,.211);
	if(v<.25) return vec3(.271,.238,.279);
	if(v<.44) return vec3(.387,.331,.362);
	if(v<.63) return vec3(.528,.445,.445);
	if(v<.79) return vec3(.65,.559,.515);
	return vec3(.809,.693,.577);
}

void fragment(){
	float kind=frame.x;
	float heat=frame.y;
	float seed=frame.z;
	vec2 grid=kind==1. ? vec2(13.,39.) : (kind==2. && heat<1. ? vec2(11.) : vec2(51.));
	vec2 p=(floor(UV*grid)+.5)/grid*2.-1.;
	vec3 ink;
	if(kind==1.){
		// A tapered tongue with a fork, pointing along its projected trajectory.
		float y=(1.-p.y)*.5;
		float x=abs(p.x+.17*sin(y*5.+seed)*y);
		float blade=.87*(1.-y)-x+.09*sin(y*18.+seed);
		if(blade<0. || (y<.32 && x>.54+y)) discard;
		ink=fire(.13+.52*heat+.61*blade-.27*y);
	}else if(kind==2.){
		vec2 a=abs(p);
		float tip=max(a.x,a.y);
		float star=tip+min(a.x,a.y)*(1.37+tip*9.);
		if(star>1. && (a.x+a.y>.82 || abs(a.x-a.y)>.065)) discard;
		ink=fire(min(heat,1.)+.36-.62*star);
	}else{
		float time=frame.w;
		vec2 phase=vec2(seed*4.3,seed*.74+time);
		float curl=field(phase+p*2.34);
		float chips=field(phase+p*5.5);
		vec2 q=p+vec2(.15*(curl-.5),.10*(chips-.5));
		// Overlapping lobes create scalloped contours and secondary bands
		// of shade, without transparent discs or a soft airbrush falloff.
		float body=.67-length(q);
		float lobes=-1.;
		for(int i=0;i<6;i++){
			float a=float(i)*1.0472+seed;
			float rad=.33+.082*sin(seed*8.+float(i)*2.36+time);
			vec2 c=vec2(cos(a),sin(a))*(.83-rad*.84);
			lobes=max(lobes,rad-length(q-c));
		}
		float grain=.15*(curl-.5)+.111*(chips-.5);
		float cool=smoothstep(.18,.91,-heat);
		float d=max(body,lobes)+grain-cool*(.36+.59*chips);
		if(d<0.) discard;
		float billow=max(.86*body,lobes+.11)+grain;
		float speck=hash(floor(p*23.)+seed);
		float light=.69*billow+.17-.34*p.y-.16*p.x+.22*(curl-.5)+.26*(chips-.5)+.075*(speck-.5);
		if(d<.036) light-=.22;
		else if(d<.12 && p.y+.53*p.x<-.51) light+=.105;
		if(kind==3.){
			ink=ash(light*.69+.39)*vec3(1.20,1.11,.92);
			if(light>.55) ink=vec3(.979,.824,.586);
		}else{
			float temp=heat+.55*billow+.21*(curl-.5)+.164*(chips-.5)+.095*p.y;
			float glow=heat+.42*p.y+.22*(chips-.5);
			ink=ash(light*(1.-.44*cool)+.37*cool);
			if(temp>.43){
				float tone=1.51*(temp-.43)+.38*d+.044*(speck-.5);
				if(d<.043) tone-=.22;
				ink=fire(tone);
			}else if(glow>.23 && d<.15 && heat>-.06){
				ink=fire(.11+glow*.48);
			}
		}
	}
	ALBEDO=pow(ink,vec3(2.2));
}
