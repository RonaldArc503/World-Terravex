shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled, depth_draw_never;
global uniform float world_clock;
uniform float rain=0.;
uniform float rain_time=0.;
varying vec3 pos;
#include "res://render/sky.gdshaderinc"
#include "res://render/world_rim.gdshaderinc"
#include "res://render/geography.gdshaderinc"
#include "res://render/brush.gdshaderinc"
instance uniform bool edit_piece=false;
uniform bool open_sea=false;
uniform float sea_level=.32;
uniform float extent=96.;
uniform sampler2D scene_depth:hint_depth_texture,filter_nearest,repeat_disable;
uniform vec2 drinking_spot=vec2(-500.);
// Centre XZ, current damage radius and elapsed impact time. The impact
// clock keeps moving even when the player pauses the calendar.
uniform vec4 surges[4];
uniform int surge_count=0;
uniform sampler2D crater_map:filter_linear,repeat_disable;
uniform bool cratered=false;
uniform float flood_clock=0.;
float hash(vec2 p){
	vec3 a=fract(vec3(p.xyx)*vec3(.1031,.11369,.13787));
	a+=dot(a,a.yzx+19.19);
	return fract((a.x+a.y)*a.z);
}
float n(vec2 p){
	vec2 i=floor(p), t=fract(p);
	t=t*t*(3.-2.*t);
	return mix(mix(hash(i),hash(i+vec2(1,0)),t.x),mix(hash(i+vec2(0,1)),hash(i+1.),t.x),t.y);
}
// A submerged shelf is wider than the last edited grid square. Neighbouring
// soundings soften the transition from a painted channel to the open sea.
vec2 sounding(vec2 p){
	vec4 bed=geography(p);
	float cut=cratered ? textureLod(crater_map,p/(extent*2.+1.)+.5,0.).r : 0.;
	return vec2(clamp(sea_level-bed.r+cut,.0,5.),bed.a);
}
float shelf(vec2 p,float depth,float ripple){
	vec2 offset=vec2(1.29,.54);
	vec2 crosswise=vec2(-offset.y,offset.x);
	vec2 site=p+(ripple-.5)*vec2(.94,.81);
	vec2 close=sounding(site+offset)+sounding(site-offset)+sounding(site+crosswise)+sounding(site-crosswise);
	vec2 spread=sounding(site+offset*2.)+sounding(site-offset*2.)+sounding(site+crosswise*2.)+sounding(site-crosswise*2.);
	vec2 centre=sounding(site);
	float cover=.21*centre.y+.07*close.y+.1275*spread.y;
	float level=.58*centre.x+.077*close.x+.028*spread.x;
	float slope=mix(5.,level,smoothstep(.02,.94,cover));
	return mix(depth,slope,smoothstep(.17,1.03,depth));
}
void vertex(){
	if(edit_piece){
		vec2 xz=VERTEX.xz+MODEL_MATRIX[3].xz;
		vec4 water=geography(xz);
		vec2 east=vec2(1.,0.);
		vec4 neighbours=geography(xz+east)+geography(xz-east)+geography(xz+east.yx)+geography(xz-east.yx);
		// Premultiplied heights keep the same level up to the last sample.
		if(water.b<.001) water=neighbours;
		if(water.b<.001){
			vec2 diagonal=vec2(1.);
			water=geography(xz+diagonal)+geography(xz-diagonal)+geography(xz+vec2(1.,-1.))+geography(xz-vec2(1.,-1.));
		}
		VERTEX.y=water.b>.001 ? water.g/water.b : sea_level;
		UV=vec2(xz.x*.09,0.);
		COLOR=vec4(0.,.58+.42*smoothstep(1.2,4.,neighbours.b),0.,1.);
	}
	pos=VERTEX+MODEL_MATRIX[3].xyz;
}
void fragment(){
	if(has_edits){
		vec4 water=geography(pos.xz);
		bool local=water.a>.06;
		// A connected inlet shares one unbroken surface with the open sea.
		// Only an inland lake above sea level needs a second water mesh.
		if(open_sea) local=local && water.b>.001 && abs(water.g/water.b-sea_level)>.005;
		if(edit_piece!=local) discard;
		if(edit_piece && water.b<.015) discard;
	}
	float t=world_clock;
	float drop=UV.y;
	float spray=COLOR.r;
	float rapid=max(drop,spray);
	float speed=mix(.46,.035,COLOR.g)+rapid*.65;
	float detail=1.-smoothstep(.1,.34,length(fwidth(pos.xz)));
	vec2 p=floor(pos.xz*12.)/12.;
	// U follows the centre of the channel. A still lake only sees wind.
	vec2 flow=vec2(UV.x*4.6,p.y-t*speed);
	float f=n(flow*vec2(1.27,.57)+.48*n(p*.41));
	float current=1.-COLOR.g;
	if(COLOR.g>.01){
		f=mix(f,n(vec2(p.x*.43,flow.y*.71)),COLOR.g);
	}
	float g=n(p*vec2(.62,1.4)+vec2(t*.091,-t*speed*.78));
	float ripple=f*.59+g*.41;
	float riffle=current<.05 ? .5 : n(flow*vec2(3.36,2.2)+g*1.25);
	float glimmer=floor((.67*ripple+.33*riffle)*8.)/8.;
	float depth=texture(scene_depth,SCREEN_UV).r;
	vec4 at_bottom=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,depth,1.);
	float thickness=max(0.,VERTEX.z-at_bottom.z/at_bottom.w);
	float column=thickness;
	if(open_sea && has_edits && !edit_piece) column=shelf(p,thickness,ripple);
	float shallow=1.-smoothstep(.12,2.65,column);
	vec3 pool=mix(vec3(.044,.104,.179),vec3(.135,.245,.286),shallow);
	if(edit_piece || open_sea){
		float dark=smoothstep(2.,5.,column);
		pool=mix(pool,vec3(.019,.057,.124)*(.87+.24*n(p*.18)),dark);
		pool+=vec3(-.013,.061,.047)*shallow;
	}
	pool+=vec3(.107,.122,.136)*(glimmer-.42)*(.55+.45*current);
	float shine=smoothstep(.695,.871,.63*ripple+.37*riffle)*(.28+detail*.72)*(.32+.68*current);
	pool+=vec3(.094,.115,.14)*shine;
	pool+=vec3(.14,.17,.19)*step(.79,.73*riffle+.27*g)*detail*current;
	vec3 light=vec3(.57,.75,.81);
	// Contact foam breaks up around the real depth of submerged rocks.
	float edge=(1.-smoothstep(.025,.19,thickness))*smoothstep(.31,.69,g);
	float wake=(1.-smoothstep(.03,.095,abs(thickness-.21-.16*sin(t*2.3+p.y*4.))))*step(.53,f);
	float foam=max(edge*.85,wake*.4*detail)*(.18+.82*current);
	if(edit_piece || open_sea){
		float tide=1.-smoothstep(.03,.2,thickness);
		foam=max(foam,tide*(.24+.52*step(.39,g))+.16*wake);
	}
	if(cratered && !edit_piece){
		vec4 cut=texture(crater_map,pos.xz/(extent*2.+1.)+.5);
		// Divide out the interpolated mask so a dry neighbour never
		// shortens the arrival time at the fringe of an inlet.
		bool fill=cut.g>.09;
		if(fill!=(COLOR.b>.5)) discard;
		if(fill){
			float age=flood_clock-cut.b/cut.g+.19*(ripple-.5);
			if(age<0.) discard;
			float breaker=1.-smoothstep(.025,.35,age);
			float swirls=step(.57,ripple)*(1.-smoothstep(.19,1.4,age));
			foam=max(foam,max(.79*edge,.92*breaker+.42*swirls));
			pool+=vec3(.015,.059,.064)*step(.48,glimmer)*(1.-smoothstep(.4,2.2,age));
		}
	}
	if(rapid>.001){
		float jet=n(vec2(floor(UV.x*66.)*.27,pos.y*.51+t*1.94));
		float thread=n(vec2(floor(UV.x*54.)*.54,pos.y*.13+t*.48));
		float streak=smoothstep(.29,.8,.52*jet+.48*thread);
		pool=mix(pool,mix(vec3(.069,.181,.255),light,.18+.78*streak),drop);
		float churn=n(flow*vec2(3.4,3.1)+t*.28);
		float crest=smoothstep(.32,.75,.48*f+.52*churn);
		foam=max(foam,smoothstep(.32,.83,spray*(.48+.83*crest))*.91);
		foam=max(foam,drop*step(.66,jet)*thread);
	}
	pool=mix(pool,light,foam);
	float dist=length(p-drinking_spot);
	if(dist<1.25){
		float ring=step(.84,fract(dist*2.2-t*1.8))*(1.-dist/1.25);
		pool=mix(pool,light,ring*.8);
	}
	if(rain>.01 && drop<.2){
		vec2 cell=floor(pos.xz*1.08);
		float phase=rain_time*1.87+hash(cell);
		float age=fract(phase);
		vec2 seed=cell+floor(phase);
		vec2 point=.28+.44*vec2(hash(seed+2.),hash(seed+17.));
		float r=length(fract(pos.xz*1.08)-point);
		float ring=(1.-smoothstep(.012,.045,abs(r-.28*age)))*(1.-age);
		pool=mix(pool,light,ring*rain*.85);
	}
	vec3 reflection=vec3(0.);
	if(surge_count>0){
		float crest=0.;
		float trough=0.;
		float warmth=0.;
		for(int i=0;i<min(surge_count,4);i++){
			vec4 wave=surges[i];
			float age=wave.w;
			float radius=length(p-wave.xy);
			float behind=wave.z-radius;
			if(age<0. || behind<0.) continue;
			// A double breaker follows the moving front. Break the second
			// stripe up with the existing current, including in still lakes.
			float chop=(g-.5)*1.24+(f-.5)*.86;
			float lag=behind+chop;
			float lip=1.-smoothstep(.37,.87,abs(lag-.84));
			float echo=(1.-smoothstep(.15,.52,abs(lag-2.65)))*step(.39,ripple);
			float breaker=max(lip,.79*echo)*(1.-smoothstep(3.9,4.56,age));
			// The slower ripples keep travelling after the flash. Shallow
			// water catches more of their white tips along the banks.
			float phase=fract((radius-chop-age*5.7)*.265);
			float train=smoothstep(1.,3.,lag)*(1.-smoothstep(5.1,7.9,age));
			train*=.27+.18*shallow+.43*(1.-smoothstep(6.,24.,behind));
			float tip=(1.-smoothstep(.05,.125,abs(phase-.5)))*step(.34,glimmer);
			crest=max(crest,max(breaker,tip*train));
			trough=max(trough,train*step(.73,phase));
			float flash=(1.-smoothstep(.23,2.65,age))*(1.-smoothstep(4.,72.,radius));
			warmth=max(warmth,flash*(.18+.64*glimmer+.34*step(.62,glimmer)));
		}
		crest=floor(crest*5.+.5)*.2;
		pool*=1.-.38*trough;
		pool=mix(pool,vec3(.42,.83,.96),crest);
		foam=max(foam,crest);
		reflection=vec3(1.,.38,.054)*warmth+vec3(.51,.68,.74)*crest;
	}
	pool*=sky_shade(pos.xz,t);
	ALBEDO=pool;
	EMISSION=pool*(.082+.16*foam+.055*drop)+reflection;
	ALPHA=min(1.,mix(.53,.94,smoothstep(.0,1.58,thickness))+.56*max(foam,drop));
	if(open_sea || edit_piece) ALPHA=max(ALPHA,mix(.73,1.,smoothstep(.39,2.6,column)));
	float rim = world_rim(pos.xz, vec2(extent)-abs(pos.xz), 2. / (PROJECTION_MATRIX[1][1] * VIEWPORT_SIZE.y));
	ALBEDO *= 1. - rim;
	EMISSION = mix(EMISSION,vec3(.56,.88,.99),rim);
	ALBEDO=brush_tint(pos.xz,extent*2.+1.,ALBEDO);
	ALPHA = max(ALPHA,rim);
	if(!FRONT_FACING){NORMAL=-NORMAL;}
}
