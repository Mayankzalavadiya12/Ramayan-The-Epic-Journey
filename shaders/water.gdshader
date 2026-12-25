shader_type spatial;
render_mode cull_disabled;
// River: moving ripples, sky colour at a low angle, see-through near the bank.
uniform sampler2D ripple : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D depth_map : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec3 shallow : source_color = vec3(0.23, 0.42, 0.36);
uniform vec3 deep : source_color = vec3(0.03, 0.13, 0.15);
uniform vec3 sky : source_color = vec3(0.72, 0.78, 0.78);
uniform vec2 flow = vec2(0.05, 0.008);
uniform float shine : hint_range(0, 1) = 0.45;
uniform float glitter : hint_range(0, 1) = 0.6;
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 uv = world.xz * 0.11;
	vec3 a = texture(ripple, uv + flow * TIME).xyz * 2.0 - 1.0;
	vec3 b = texture(ripple, uv * 2.3 - flow.yx * TIME * 1.7).xyz * 2.0 - 1.0;
	vec3 normal = normalize(vec3((a.xy + b.xy) * 0.20, 1.0).xzy);
	NORMAL = normalize((VIEW_MATRIX * vec4(normal, 0.0)).xyz);
	float depth = textureLod(depth_map, SCREEN_UV, 0.0).r;
	vec4 below = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, depth, 1.0);
	float thickness = clamp(VERTEX.z - below.z / below.w, 0.0, 6.0);
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	vec3 color = mix(shallow, deep, smoothstep(0.0, 2.6, thickness));
	float foam = smoothstep(0.35, 0.0, thickness + a.x * 0.25) * 0.6;
	ALBEDO = mix(color, vec3(0.85, 0.9, 0.88), foam);
	EMISSION = sky * edge * shine;
	ALPHA = clamp(smoothstep(0.0, 1.1, thickness) * 0.55 + 0.35 + edge * 0.3, 0.0, 0.97);
	ROUGHNESS = mix(0.26, 0.09, glitter / 0.6);
	SPECULAR = glitter;
}
