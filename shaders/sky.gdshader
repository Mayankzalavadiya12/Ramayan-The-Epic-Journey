shader_type sky;
// A painted sky with soft clouds and a sun glow. It does not use TIME, so the
// engine draws its reflections only once.
uniform vec3 top : source_color = vec3(0.20, 0.42, 0.68);
uniform vec3 horizon : source_color = vec3(0.92, 0.78, 0.58);
uniform vec3 ground : source_color = vec3(0.35, 0.33, 0.24);
uniform vec3 sun_color : source_color = vec3(1.0, 0.80, 0.50);
uniform vec3 cloud_light : source_color = vec3(1.0, 0.92, 0.80);
uniform vec3 cloud_dark : source_color = vec3(0.60, 0.60, 0.66);
uniform float clouds : hint_range(0, 1) = 0.5;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) {
	float v = 0.0; float a = 0.5;
	for (int i = 0; i < 5; i++) { v += a * noise(p); p = p * 2.03 + 17.0; a *= 0.5; }
	return v;
}

void sky() {
	float h = EYEDIR.y;
	vec3 color = mix(horizon, top, pow(clamp(h, 0.0, 1.0), 0.45));
	float sun = max(dot(EYEDIR, LIGHT0_DIRECTION), 0.0);
	color += sun_color * (pow(sun, 6.0) * 0.18 + pow(sun, 60.0) * 0.35);
	if (h > 0.01) {
		vec2 uv = EYEDIR.xz / (h + 0.16) * 0.9;
		float n = fbm(uv * 1.3 + 3.0);
		float cover = smoothstep(1.0 - clouds * 0.75, 1.15 - clouds * 0.45, n + 0.12);
		float lit = smoothstep(0.0, 0.35, n - fbm(uv * 1.3 + 3.0 + LIGHT0_DIRECTION.xz * 0.25) + 0.16);
		vec3 cloud = mix(cloud_dark, cloud_light, lit) + sun_color * pow(sun, 8.0) * 0.35;
		color = mix(color, cloud, cover * smoothstep(0.01, 0.16, h) * 0.9);
	}
	color += sun_color * smoothstep(0.99955, 0.9998, sun) * 6.0;
	COLOR = mix(color, mix(horizon, ground, 0.65), smoothstep(0.0, -0.12, h));
}
