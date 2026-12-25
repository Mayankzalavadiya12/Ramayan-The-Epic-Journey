shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;
// Leaves and grass: cut-out texture, soft light through the leaf, and wind.
uniform sampler2D albedo_map : source_color, filter_linear_mipmap, repeat_disable;
uniform float cut = 0.42;
uniform float wind = 0.12;
uniform float wind_speed = 1.3;
uniform float translucency = 0.3;
uniform vec3 tint : source_color = vec3(1.0);
uniform float fade_start = 0.0;
uniform float fade_end = 0.0;
varying float far;

void vertex() {
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float sway = sin(TIME * wind_speed + world.x * 0.35 + world.z * 0.28) + 0.45 * sin(TIME * wind_speed * 2.7 + world.x * 1.7 + world.y);
	VERTEX.xz += vec2(0.8, 0.5) * sway * wind * COLOR.a * COLOR.a;
	far = fade_end > 0.0 ? smoothstep(fade_start, fade_end, distance(world, CAMERA_POSITION_WORLD)) : 0.0;
	VERTEX.y *= 1.0 - far;
	COLOR.rgb *= fract(sin(dot(MODEL_MATRIX[3].xz, vec2(12.98, 78.23))) * 43758.5) * 0.3 + 0.85;
}

void fragment() {
	vec4 leaf = texture(albedo_map, UV);
	ALBEDO = leaf.rgb * COLOR.rgb * tint;
	if (leaf.a < cut) {
		discard;
	}
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	NORMAL = normalize(NORMAL);
	ROUGHNESS = 0.75;
	SPECULAR = 0.15;
	BACKLIGHT = leaf.rgb * COLOR.rgb * vec3(1.0, 1.05, 0.4) * translucency;
}
