// Shade the last pixels of the existing bank and water surfaces.
// Screen-space derivatives keep the border narrow on slopes and at any zoom.
float rim_ticks(float along, float spacing) {
	float phase = abs(fract(along / spacing + .5) - .5);
	return 1.0 - smoothstep(.23, .34, phase);
}

float world_rim(vec2 point_xz, vec2 inset, float metres_per_pixel) {
	vec2 dx = dFdx(inset);
	vec2 dy = dFdy(inset);
	vec2 pixels = inset / max(sqrt(dx*dx + dy*dy), vec2(.00001));
	float edge = min(pixels.x, pixels.y);
	if (edge > 2.2 || edge < 0.) return 0.;
	float along = pixels.x < pixels.y ? point_xz.y : point_xz.x;
	// Crossfade between world-anchored patterns instead of sliding dashes.
	float band = log2(max(.001, 13. * metres_per_pixel));
	float spacing = exp2(floor(band));
	float ticks = mix(rim_ticks(along, spacing), rim_ticks(along, spacing*2.), smoothstep(.18,.82,fract(band)));
	return (1. - smoothstep(.95,2.15,edge)) * ticks * .82;
}
