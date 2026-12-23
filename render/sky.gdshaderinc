// Broad moving pockets of cool shade, shared by terrain, cards and water.
vec3 sky_shade(vec2 world_pos,float seconds) {
	vec2 p=world_pos+vec2(seconds*.46,-seconds*.19);
	float clouds=sin(p.x*.148+p.y*.14-.4)+cos(p.y*.207-1.43)+.26*sin(p.y*.62+p.x*.49);
	float light=smoothstep(-1.55,1.14,clouds);
	return mix(vec3(.66,.74,.84),vec3(1.,1.,1.),light);
}
