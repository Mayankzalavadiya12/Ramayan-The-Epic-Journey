shader_type spatial;
// Characters: colour comes from the model's painted vertices.
uniform float roughness : hint_range(0, 1) = 0.6;
uniform float metallic : hint_range(0, 1) = 0.0;
uniform float rim : hint_range(0, 1) = 0.25;
uniform float specular : hint_range(0, 1) = 0.4;
uniform float brightness = 1.0;
instance uniform float flash : hint_range(0, 1) = 0.0;

void fragment() {
	ALBEDO = mix(COLOR.rgb * brightness, vec3(1.0, 0.35, 0.25), flash * 0.3);
	ROUGHNESS = roughness;
	METALLIC = metallic;
	SPECULAR = specular;
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = COLOR.rgb * edge * rim + vec3(0.8, 0.15, 0.05) * flash * 0.18;
}
