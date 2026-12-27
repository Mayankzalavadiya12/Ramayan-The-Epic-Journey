shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_disabled;
// Warriors drawn by the hundred. Each one's pose is read from two pictures (a
// row is a frame, a column is a point) and blended between two frames.
// INSTANCE_CUSTOM: frame, next frame, blend, flash when struck.

uniform sampler2D points : filter_nearest;
uniform sampler2D normals : filter_nearest;

varying float flash;

void vertex() {
	int column = VERTEX_ID;
	int from = int(INSTANCE_CUSTOM.r + 0.5);
	int to = int(INSTANCE_CUSTOM.g + 0.5);
	VERTEX = mix(texelFetch(points, ivec2(column, from), 0).rgb, texelFetch(points, ivec2(column, to), 0).rgb, INSTANCE_CUSTOM.b);
	NORMAL = normalize(mix(texelFetch(normals, ivec2(column, from), 0).rgb, texelFetch(normals, ivec2(column, to), 0).rgb, INSTANCE_CUSTOM.b));
	flash = INSTANCE_CUSTOM.a;
}

void fragment() {
	// The colour already holds the warrior's own, times the tint of his rank.
	ALBEDO = mix(pow(COLOR.rgb, vec3(0.72)), vec3(1.0, 0.45, 0.3), flash);
	ROUGHNESS = 0.85;
	// Lifted a little, so that dark ranks do not turn into black shapes.
	EMISSION = COLOR.rgb * 0.18 + vec3(0.6, 0.15, 0.05) * flash;
}
