shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;
// Scanned plants: real leaf shapes, light through the leaf, and wind.
uniform sampler2D albedo_map : source_color, filter_linear_mipmap;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap;
uniform float wind = 0.05;
uniform float translucency = 0.35;
uniform vec3 tint : source_color = vec3(1.0);

void vertex() {
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float sway = sin(TIME * 1.3 + world.x * 0.5 + world.z * 0.4) + 0.4 * sin(TIME * 3.1 + world.x * 2.0 + world.y * 2.0);
	VERTEX.xz += vec2(0.8, 0.5) * sway * wind * COLOR.a * COLOR.a;
	COLOR.rgb *= fract(sin(dot(MODEL_MATRIX[3].xz, vec2(12.98, 78.23))) * 43758.5) * 0.3 + 0.9;
}

void fragment() {
	vec3 leaf = texture(albedo_map, UV).rgb * COLOR.rgb * tint * 1.25;
	ALBEDO = leaf;
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	NORMAL_MAP = texture(normal_map, UV).rgb;
	ROUGHNESS = 0.6;
	SPECULAR = 0.25;
	BACKLIGHT = leaf * vec3(1.0, 1.05, 0.5) * translucency;
}
