shader_type spatial;
// Stone, wood, plaster, thatch: a seamless texture projected from three sides,
// tinted by painted vertex colour. The models need no UV maps.
uniform sampler2D albedo_map : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap, repeat_enable;
uniform float scale = 0.5;
uniform float roughness : hint_range(0, 1) = 0.85;
uniform float normal_strength = 0.8;
uniform vec3 tint : source_color = vec3(1.0);
uniform float brightness = 1.0;
uniform float moss : hint_range(0, 1) = 0.0;
varying vec3 world_position;
varying vec3 world_normal;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	vec3 blend = pow(abs(world_normal), vec3(6.0));
	blend /= blend.x + blend.y + blend.z;
	vec3 p = world_position * scale;
	vec2 side_x = vec2(p.z, -p.y);
	vec2 side_y = p.xz;
	vec2 side_z = vec2(p.x, -p.y);
	vec3 color = texture(albedo_map, side_x).rgb * blend.x + texture(albedo_map, side_y).rgb * blend.y + texture(albedo_map, side_z).rgb * blend.z;
	vec3 nx = texture(normal_map, side_x).xyz * 2.0 - 1.0;
	vec3 ny = texture(normal_map, side_y).xyz * 2.0 - 1.0;
	vec3 nz = texture(normal_map, side_z).xyz * 2.0 - 1.0;
	vec3 bump = vec3(0.0, -nx.y, nx.x) * blend.x + vec3(ny.x, 0.0, ny.y) * blend.y + vec3(nz.x, -nz.y, 0.0) * blend.z;
	vec3 normal = normalize(world_normal + bump * normal_strength);
	color *= COLOR.rgb * tint * brightness;
	float green = moss * smoothstep(0.45, 0.85, normal.y);
	color = mix(color, vec3(0.13, 0.17, 0.05) * (0.6 + color.g), green);
	ALBEDO = color;
	NORMAL = normalize((VIEW_MATRIX * vec4(normal, 0.0)).xyz);
	ROUGHNESS = roughness;
	SPECULAR = 0.3;
}
