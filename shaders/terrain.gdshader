shader_type spatial;
// Ground: grass, forest soil, path sand and rock.
// Vertex colour: r = soil, g = sand, b = rock.
uniform sampler2D grass_map : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D soil_map : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D sand_map : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D rock_map : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D grass_normal : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D soil_normal : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D rock_normal : hint_normal, filter_linear_mipmap, repeat_enable;
uniform float bump = 0.55;
uniform vec3 grass_tint : source_color = vec3(1.0);
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	UV = world.xz * 0.28;
	TANGENT = vec3(1.0, 0.0, 0.0);
	BINORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	vec3 grass = texture(grass_map, UV).rgb;
	// A second, larger sample hides the repeating pattern.
	vec3 wide = texture(grass_map, UV * 0.13 + 0.37).rgb;
	grass = grass * (0.55 + wide.g * 1.5) * grass_tint;
	vec3 soil = texture(soil_map, UV * 0.9).rgb;
	vec3 sand = texture(sand_map, UV * 0.8).rgb;
	vec3 rock = texture(rock_map, UV * 0.45).rgb;
	float rough = grass.g * 2.0 - 0.45;
	float a = smoothstep(0.3, 0.7, COLOR.r - rough * 0.25);
	float b = smoothstep(0.35, 0.65, COLOR.g - (soil.r - 0.3) * 0.5);
	float c = smoothstep(0.35, 0.65, COLOR.b + (rock.r - 0.3) * 0.5);
	vec3 color = mix(grass, soil, a);
	color = mix(color, sand, b);
	color = mix(color, rock, c);
	ALBEDO = color * (0.85 + 0.3 * wide.g);
	vec3 rough_normal = mix(texture(grass_normal, UV).rgb, texture(soil_normal, UV * 0.9).rgb, clamp(a + b, 0.0, 1.0));
	NORMAL_MAP = mix(rough_normal, texture(rock_normal, UV * 0.45).rgb, c);
	NORMAL_MAP_DEPTH = bump;
	ROUGHNESS = 0.92;
	SPECULAR = 0.2;
}
