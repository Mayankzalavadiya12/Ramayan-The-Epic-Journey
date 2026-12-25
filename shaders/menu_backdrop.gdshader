shader_type canvas_item;
// Brings the painted menu picture to life: ripples on the river, light on the
// water, sun rays, leaves in the wind and a boat that rocks.
// Motion map: red = river, green = leaves, blue = open sky, alpha = boat.

uniform sampler2D motion_map : filter_linear, repeat_disable;
uniform vec2 sun = vec2(0.646, 0.332);
uniform float dim : hint_range(0.0, 1.0) = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	vec2 uv = UV;
	vec4 area = texture(motion_map, uv);
	float river = area.r;
	float leaves = area.g;
	float sky = area.b;
	float boat = area.a;
	float near = clamp((uv.y - 0.71) / 0.17, 0.0, 1.0);

	// River
	float wave = sin(uv.y * mix(520.0, 170.0, near) - TIME * 1.7 + sin(uv.x * 26.0 + TIME * 0.5) * 1.6);
	wave += 0.6 * sin(uv.y * mix(300.0, 95.0, near) + uv.x * 38.0 + TIME * 1.1);
	uv.x += river * wave * mix(0.0006, 0.0021, near);
	uv.y += river * wave * mix(0.0002, 0.0008, near);
	// Leaves
	float gust = 0.6 + 0.4 * sin(TIME * 0.35 + uv.x * 3.0);
	uv.x += leaves * gust * (sin(TIME * 1.15 + uv.x * 11.0 + uv.y * 8.0) * 0.0019 + sin(TIME * 2.7 + uv.x * 60.0 + uv.y * 47.0) * 0.0005);
	uv.y += leaves * gust * sin(TIME * 0.9 + uv.x * 15.0) * 0.0012;
	// Boat
	uv.y += boat * (sin(TIME * 0.8) * 0.0016 + (uv.x - 0.544) * sin(TIME * 0.6) * 0.02);

	vec3 color = texture(TEXTURE, uv).rgb;

	// Sparkles in the sun's path on the water
	float path = exp(-pow((uv.x - sun.x) / mix(0.022, 0.05, near), 2.0));
	float bits = noise(vec2(uv.x * 150.0, uv.y * 420.0 - TIME * 1.4)) * noise(vec2(uv.x * 90.0 + TIME * 0.7, uv.y * 260.0));
	color += river * vec3(1.0, 0.72, 0.35) * smoothstep(0.36, 0.62, bits) * (path * 0.95 + 0.10);

	// Sun glow and slow rays
	vec2 to_sun = (UV - sun) * vec2(1.693, 1.0);
	float far = length(to_sun);
	float angle = atan(to_sun.y, to_sun.x);
	float rays = 0.5 + 0.5 * sin(angle * 9.0 + TIME * 0.13) * sin(angle * 14.0 - TIME * 0.09);
	float breathe = 0.85 + 0.15 * sin(TIME * 0.7);
	color += vec3(1.0, 0.62, 0.25) * exp(-far * 6.5) * 0.24 * breathe;
	color += vec3(1.0, 0.70, 0.36) * rays * smoothstep(0.62, 0.08, far) * smoothstep(0.05, 0.11, far) * (0.03 + 0.12 * sky);

	// Mist that drifts over the far bank
	float band = exp(-pow((UV.y - 0.69) / 0.035, 2.0));
	float mist = noise(vec2(UV.x * 7.0 - TIME * 0.05, UV.y * 20.0)) * noise(vec2(UV.x * 15.0 + TIME * 0.03, UV.y * 30.0 + 4.0));
	color = mix(color, vec3(1.0, 0.80, 0.62), band * mist * 0.55);

	color = mix(color, color * vec3(0.20, 0.22, 0.32), dim);
	COLOR = vec4(color, 1.0);
}
