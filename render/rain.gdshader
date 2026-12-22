shader_type canvas_item;
render_mode unshaded;
uniform float seconds;
uniform float amount;
uniform float zoom_fade;
uniform float wind;
uniform float flash;

float hash12(vec2 p) {
	vec3 a=fract(p.xyx*vec3(.1031,.1030,.0973));
	a+=dot(a,a.yzx+33.33);
	return fract((a.x+a.y)*a.z);
}

// All drops in a layer travel through the same wind field. Quantise the
// projected positions at viewport resolution to match the character pixels.
float layer(vec2 p,float size,float velocity,float seed) {
	float slant=wind*(.13+.17*amount);
	p.x+=p.y*slant;
	p.y-=seconds*velocity;
	vec2 grid=vec2(size,size*1.75);
	vec2 cell=floor(p/grid);
	float r=hash12(cell+seed);
	vec2 at=mod(p,grid);
	float length_px=(3.+amount*5.)*size/24.;
	float x=abs(at.x-2.-(size-4.)*hash12(cell.yx+22.+seed));
	float y=at.y-(grid.y-length_px)*hash12(cell-seed);
	return step(r,amount*.85)*step(x,.57)*step(0.,y)*step(y,length_px)*(.48+.52*y/length_px);
}

void fragment() {
	vec2 p=floor(FRAGCOORD.xy);
	float streaks=0.;
	if (zoom_fade>.01) {
		streaks=.35*layer(p,18.,190.,3.1)+.62*layer(p,28.,314.,11.7);
		streaks*=zoom_fade;
	}
	float haze=amount*(.055+.085*(1.-UV.y));
	float glow=flash*.12;
	float alpha=clamp(haze+streaks+glow,0.,.88);
	vec3 tint=mix(vec3(.17,.27,.40),vec3(.79,.91,1.),(glow+streaks)/max(.0001,alpha));
	COLOR=vec4(tint,alpha);
}
