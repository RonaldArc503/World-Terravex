uniform sampler2D burn_map:hint_default_black,filter_linear,repeat_disable;
uniform float tree_span=0.;
// Trees outside the simulation radius may show a dry side, never lose fruit.
float dry_leaves(vec2 base){
	if(tree_span<=0.) return 0.;
	vec2 uv=(base+.5)/tree_span+.5;
	vec2 dx=vec2(2.45/tree_span,0.);
	return max(max(textureLod(burn_map,uv+dx,0.).r,textureLod(burn_map,uv-dx,0.).r),
		max(textureLod(burn_map,uv+dx.yx,0.).r,textureLod(burn_map,uv-dx.yx,0.).r));
}
