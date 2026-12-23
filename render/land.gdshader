shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
global uniform float world_clock;
uniform float rain=0.;
varying vec3 wp;
uniform sampler2D burn_map:hint_default_black,filter_linear,repeat_disable;
uniform float span=192.;
uniform bool overview=false;
uniform sampler2D crater_map:filter_linear,repeat_disable;
uniform bool cratered=false;
varying float cut;
#include "res://render/sky.gdshaderinc"
#include "res://render/world_rim.gdshaderinc"
#include "res://render/geography.gdshaderinc"
#include "res://render/brush.gdshaderinc"
uniform sampler2D edit_tint:filter_linear,repeat_disable;
instance uniform bool edit_piece=false;
instance uniform bool relief=false;
instance uniform bool river_bed=false;
uniform sampler2D canopy:filter_linear,repeat_disable;
uniform sampler2D trunks:filter_linear,repeat_disable;
uniform sampler2D footpaths:filter_linear,repeat_disable;

#include "res://render/domain.gdshaderinc"
uniform bool domain_lines=false;
uniform int relation_mode=0;
uniform float relation_pulse=0.;
uniform vec4 ally_mark : source_color = vec4(0.333333,0.85098,1.,1.);
uniform vec4 enemy_mark : source_color = vec4(1.,0.22353,0.22745,1.);
uniform vec4 crown_mark : source_color = vec4(1.,0.87451,0.51373,1.);

// Filtered coverage gives a continuous isoline on the actual terrain.
// Equal-coloured provinces have no internal edge, even at a triple point.
vec4 province(sampler2D stamp,vec2 uv,float scale){
	vec2 d=vec2(scale/domain_width,0.);
	vec4 l=texture(stamp,uv-d);
	vec4 r=texture(stamp,uv+d);
	vec4 t=texture(stamp,uv-d.yx);
	vec4 b=texture(stamp,uv+d.yx);
	vec4 m=(l+r+t+b)*.25;
	vec3 ink=m.rgb/max(m.a,.001);
	float coverage=smoothstep(.42,.58,m.a);
	float rim=0.;
	float stroke=0.;
	if(domain_lines){
		float coast=1.-smoothstep(.04,.225,abs(m.a-.5));
		stroke=(1.-smoothstep(.19,.36,abs(m.a-.5)))*.56;
		float divide=max(length(l.rgb*r.a-r.rgb*l.a),length(t.rgb*b.a-b.rgb*t.a));
		rim=max(coast,smoothstep(.14,.53,divide));
		stroke=max(stroke,smoothstep(.055,.17,divide)*.64);
	}
	float alpha=domain_fill ? .40*coverage : 0.;
	if(relation_mode!=0 && domain_fill){
		vec3 accent=relation_mode==1 ? ally_mark.rgb : enemy_mark.rgb;
		if(distance(ink,accent)<.065) alpha=(.55+.32*relation_pulse)*coverage;
		if(relation_mode==2 && distance(ink,crown_mark.rgb)<.065){
			float edge=max(max(distance(l.rgb,m.rgb),distance(r.rgb,m.rgb)),max(distance(t.rgb,m.rgb),distance(b.rgb,m.rgb)));
			rim=max(rim,smoothstep(.03,.30,edge));
			alpha=.46*coverage;
		}
	}
	vec3 tint=ink*ink*.62+ink*.38;
	return vec4(mix(tint*alpha*(1.-stroke),tint*.89,rim),mix(max(stroke,alpha),.95,rim));
}

float hash(vec2 p) {
	vec3 a=fract(vec3(p.xyx)*vec3(.1031,.11369,.13787));
	a+=dot(a,a.yzx+19.19);
	return fract((a.x+a.y)*a.z);
}
float noise2(vec2 p){
	vec2 i=floor(p), t=fract(p);
	t=t*t*(3.-2.*t);
	return mix(mix(hash(i),hash(i+vec2(1,0)),t.x),mix(hash(i+vec2(0,1)),hash(i+1.),t.x),t.y);
}
void vertex(){
	cut=0.;
	vec2 pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;
	if(edit_piece){
		vec4 bed=geography(pos);
		vec4 l=geography(pos-vec2(1.,0.));
		vec4 r=geography(pos+vec2(1.,0.));
		vec4 t=geography(pos-vec2(0.,1.));
		vec4 b=geography(pos+vec2(0.,1.));
		vec2 tone=textureLod(edit_tint,pos/edit_stride+.5,0.).rg;
		float margin=max(max(l.b,r.b),max(t.b,b.b));
		float beach=max(margin,bed.b);
		float cliff=tone.g;
		vec2 grade=vec2(l.a>=0.?l.r:bed.r,t.a>=0.?t.r:bed.r)-vec2(r.a>=0.?r.r:bed.r,b.a>=0.?b.r:bed.r);
		NORMAL=normalize(vec3(grade.x,2.,grade.y));
		VERTEX.y=bed.r;
		// Lift the submerged toe near the bank. The shoreline meets the
		// free surface on a slope, instead of cutting a vertical blue wall.
		float water=bed.g/max(.001,bed.b);
		float edge=bed.b*(1.-bed.b)*4.;
		if(bed.b>.001){
			VERTEX.y+=edge*max(0.,water-.19-bed.r)*.83;
		}
		float facet=hash(floor(pos*2.));
		// Keep integer cell centres fixed for residents and footpaths.
		vec2 middle=abs(fract(pos+.5)-.5)*2.;
		float inner=max(middle.x,middle.y);
		VERTEX.y+=inner*max(0.,cliff-.19)*(facet-.5)*.46;
		VERTEX.y-=inner*edge*(facet-.5)*.16;
		vec2 wiggle=middle*vec2(facet-.5,hash(pos+vec2(3.,9.))-.5);
		VERTEX.xz+=wiggle*min(.4,max(cliff,.7*beach)*.44);
		// Overlap the old mesh by a narrow skirt below its original edge.
		VERTEX.y-=.055*(1.-smoothstep(0.,.3,bed.a));
		UV=vec2(0.,-beach*.89);
		COLOR=vec4(tone.r,cliff,.96+.04*facet,1.);
	}
	if(cratered){
		cut=textureLod(crater_map,pos/(span+1.)+.5,0.).r;
		VERTEX.y-=cut/length(MODEL_MATRIX[1].xyz);
	}
	wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
	bool submerged=river_bed;
	if(has_edits){
		vec4 terrain=geography(wp.xz);
		float weight=terrain.a;
		if(!edit_piece && !relief && weight>.06) discard;
		if(edit_piece && terrain.b>.001 && wp.y<terrain.g/terrain.b) submerged=true;
		if(edit_piece && weight<.001){
			vec2 rim=vec2(.38,0.);
			float border=max(max(geography(wp.xz+rim).a,geography(wp.xz-rim).a),
				max(geography(wp.xz+rim.yx).a,geography(wp.xz-rim.yx).a));
			if(border<.001) discard;
		}
	}
	// Broad patches and a few hard edges at grass scale. Suppress subpixel flecks.
	float footprint=length(fwidth(wp.xz));
	float detail=overview ? 0. : 1.-smoothstep(.085,.25,footprint);
	vec2 p=floor(wp.xz*11.)/11.;
	float soil=noise2(p*.14);
	float patch=noise2(p*.55);
	float grain=overview ? .5 : noise2(p*2.4);
	float a=.46*soil+.32*patch+.22*grain;
	float grade=floor(a*11.)/11.;
	float dry=smoothstep(.06,.8,COLOR.r+.43*(soil-.48));
	vec3 grass=mix(vec3(.105,.185,.067),vec3(.35,.304,.093),dry);
	grass=mix(grass,vec3(.245,.293,.084),.38*step(.52,grade));
	grass*=.89+.25*grade+detail*.085*(step(.62,grain)-.26);
	// Negative V measures the sandy fringe. Positive V belongs to legacy map edges.
	float shore=smoothstep(.16,.94,-UV.y+(patch-.5)*.52+(grain-.5)*.33);
	float bare=smoothstep(.678,.81,.38*patch+.5*soil+.12*grain);
	vec3 earth=mix(vec3(.253,.189,.114),vec3(.48,.367,.221),shore);
	grass=mix(grass,earth*(.88+.25*grade),max(.79*bare,shore*.92));
	// Project along the dominant face, including height on steep walls.
	vec3 face=abs(normalize(cross(dFdx(wp),dFdy(wp))));
	vec2 q=face.y>.72 ? p : floor(vec2(face.x>face.z ? wp.z : wp.x,wp.y)*10.)*.1;
	float r=overview ? a : .64*noise2(q*.78)+.36*noise2(q*2.25);
	vec3 stone=mix(vec3(.189,.155,.152),vec3(.39,.321,.237),floor(r*5.)*.2);
	stone*=COLOR.b;
	float moss=smoothstep(.48,.685,.58*patch+.42*r)*smoothstep(.13,.72,face.y);
	stone*=1.-.073*step(.88,fract(q.y*.86+.29*r))*(1.-face.y)*detail;
	stone=mix(stone,vec3(.157,.189,.067)*COLOR.b,.72*moss);
	float ao=texture(canopy,wp.xz/span+.5).r;
	vec2 tc=(wp.xz+span*.5+.5)/span;
	// Continue soot across the unplayable apron at the edge of the map.
	vec2 scar_uv=cratered ? clamp(tc,vec2(8.5/span),vec2(1.-8.5/span)) : tc;
	vec2 scar=texture(burn_map,scar_uv).rg;
	vec4 tracks=texture(footpaths,(p+span*.5+.5)/span);
	float cleared=smoothstep(.04,.93,tracks.a*255.);
	float intact=1.-max(cleared,smoothstep(.03,.36,scar.r));
	// Living turf between lots. Traffic is cumulative, so even well-used
	// courtyards retain grass. Only a surveyed lane cuts a full dirt track.
	float meadow=smoothstep(.015,.45,tracks.g)*(1.-shore)*intact;
	float clump=floor((.34*soil+.46*patch+.20*grain)*8.)/7.;
	vec3 lawn=mix(vec3(.049,.169,.054),vec3(.239,.411,.067),clump);
	lawn*=1.+detail*(.135*step(.65,grain)-.081*step(grain,.31));
	grass=mix(grass,lawn,meadow);
	float wear=smoothstep(.44,.94,tracks.r+(a-.5)*.42);
	float trail=smoothstep(.061,.21,tracks.b+(grain-.5)*.088);
	float dirt=max(wear*mix(.63,.14,meadow),trail*.71)*intact;
	grass=mix(grass,vec3(.396,.242,.108)*(.78+.44*grade),dirt);
	// Each slab appears as its stretch of street is paved. Stagger the
	// joints in world pixels so the pattern stays fixed when orbiting.
	if(tracks.b>.22 && intact>0.){
		vec3 slab=vec3(.187,.218,.244)*(.82+.36*grade);
		float edge=smoothstep(.25,.55,tracks.b);
		float blocks=overview ? 0. : 1.-smoothstep(.18,.43,footprint);
		if(blocks>0.){
			vec2 grid=floor(wp.xz*11.);
			float row=floor(grid.y/6.);
			grid.x+=mod(row,2.)*6.+floor(hash(vec2(row,12.))*3.);
			vec2 unit=vec2(12.,6.);
			vec2 block=floor(grid/unit);
			vec2 tile=mod(grid,unit);
			float tint=hash(block);
			float chip=hash(grid);
			float seam=max(step(11.,tile.x),step(5.,tile.y));
			float bevel=max(step(tile.x,0.),step(tile.y,0.));
			float shine=bevel*step(.62,chip)*(1.-seam);
			slab*=1.+blocks*(tint-.5)*.45+detail*(-(.16+.13*tint)*seam+.26*shine+.11*(grain-.5));
			float laid=tracks.b+(tint-.5)*.22+(grain-.5)*.14;
			edge=mix(edge,smoothstep(.29,.44,laid),blocks);
			// Rough green shoulders between the turf and the outermost stones.
			float mossy=step(.52,grain+.22*(chip-.5))*(1.-smoothstep(.41,.55,tracks.b));
			slab=mix(slab,lawn*.86,meadow*detail*mossy);
		}
		grass=mix(grass,slab,edge*intact);
	}
	float shadow=texture(trunks,tc).r;
	vec2 step_uv=vec2(.768/span,0.);
	if(!overview){
		shadow+=.21*(texture(trunks,tc+step_uv).r+texture(trunks,tc-step_uv).r+
			texture(trunks,tc+step_uv.yx).r+texture(trunks,tc-step_uv.yx).r);
	}
	ao*=1.-min(1.,shadow);
	float rock=COLOR.g;
	if(edit_piece || (has_edits && relief)){
		rock=max(rock,1.-smoothstep(.47,.86,face.y));
		float ledge=floor((wp.y+.62*r+.42*patch)*1.19);
		stone*=.67+.24*fract(ledge*.729)+.30*face.y;
		stone=mix(stone,vec3(.37,.38,.41)*(.69+.51*grade)*COLOR.b,.49*smoothstep(4.,13.,wp.y));
		float frost=smoothstep(11.,18.,wp.y+2.6*(r-.5))*smoothstep(.4,.87,face.y);
		stone=mix(stone,vec3(.72,.79,.81)*(.74+.46*grade),frost);
	}
	ALBEDO=mix(grass,stone,rock)*sky_shade(wp.xz,world_clock)*mix(.65,1.,ao);
	if(scar.r>.001){
		float age=scar.r;
		float inner=scar.g;
		float broken=clamp(inner+.27*(soil-.5)+.12*(patch-.5),0.,1.);
		float centre=smoothstep(.65,.965,broken);
		float strength=smoothstep(.04,.77,age);
		float burn=strength*smoothstep(-.11,.205,broken+.17*(a-.47));
		vec3 sand=mix(vec3(.246,.196,.142),vec3(.406,.331,.233),smoothstep(.24,.77,a));
		vec3 dust=mix(sand,vec3(.173,.147,.121),.55*smoothstep(.31,.79,broken));
		float soot=smoothstep(.69,.97,age)*smoothstep(.55,.8,.59*soil+.41*patch);
		dust=mix(dust,vec3(.126,.105,.088),soot*.58);
		dust=mix(dust,vec3(.078,.069,.062)*(.88+.25*patch),centre*(.54+.4*age));
		// Small fractures remain confined to dry patches and fade at distance.
		float seam=abs(noise2(q*.79+soil*2.)-.5);
		float crack=(1.-smoothstep(.007,.023,seam))*smoothstep(.59,.72,patch);
		dust*=1.-.21*crack*detail;
		vec3 dry=mix(grass,vec3(.251,.238,.129),.75);
		vec3 bare_soil=mix(dry,dust,burn);
		bare_soil=mix(bare_soil,stone*vec3(.83,.84,.86),COLOR.g*.77);
		float cover=smoothstep(.005,.52,age)*(.51+.49*smoothstep(.0,.21,broken));
		ALBEDO=mix(ALBEDO,bare_soil*sky_shade(wp.xz,world_clock),cover);
	}
	if(cratered && abs(cut)>.01){
		float lip=smoothstep(.03,.78,-cut);
		float exposure=smoothstep(.04,1.4,cut);
		float layer=floor((wp.y+.36*patch+.15*grain)*2.5);
		vec3 basalt=mix(vec3(.087,.058,.056),vec3(.24,.17,.126),.19+.64*grade);
		basalt*=.65+.29*fract(layer*.73)+.16*step(.49,grain);
		basalt*=.7+.6*face.y;
		vec3 wall=mix(basalt,vec3(.41,.285,.17)*(.56+grade*.57),lip);
		float cover=max(lip,exposure)*(.41+.59*scar.r);
		ALBEDO=mix(ALBEDO,wall*sky_shade(wp.xz,world_clock),cover);
	}
	ALBEDO*=mix(vec3(1.),vec3(.78,.85,.96),rain);
	if(domain_fill || domain_lines){
		vec2 uv=(wp.xz+vec2(.5)+(a-.5)*.26)/domain_width+.5;
		float scale=clamp(length(fwidth(wp.xz))*.98,.56,1.05);
		vec4 layer=province(domain_now,uv,scale);
		if(domain_mix<1.) layer=mix(province(domain_before,uv,scale),layer,domain_mix);
		float light=dot(ALBEDO,vec3(.28,.57,.15));
		ALBEDO=ALBEDO*(1.-layer.a)+layer.rgb*(.36+light*1.5);
		EMISSION=layer.rgb*.205;
	}
	vec2 inset = vec2(span*.5) - abs(wp.xz);
	if (UV.y > .5) inset.x = UV.x;
	float rim = world_rim(wp.xz, inset, 2. / (PROJECTION_MATRIX[1][1] * VIEWPORT_SIZE.y));
	ALBEDO *= 1. - rim;
	EMISSION = mix(EMISSION,vec3(.56,.88,.99),rim);
	if(!submerged) ALBEDO=brush_tint(wp.xz,span+1.,ALBEDO);
	ROUGHNESS=1.;
	if(!FRONT_FACING){NORMAL=-NORMAL;}
}
