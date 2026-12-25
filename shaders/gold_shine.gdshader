shader_type canvas_item;
// A band of light that crosses gold lettering every few seconds.

uniform float every = 5.5;
uniform float speed = 1.5;

void fragment() {
	vec4 color = texture(TEXTURE, UV);
	float at = mod(TIME, every) * speed - 0.4;
	float band = exp(-pow((UV.x + UV.y * 0.35 - at) / 0.055, 2.0));
	float bright = smoothstep(0.35, 0.8, max(color.r, color.g));
	color.rgb += vec3(1.0, 0.93, 0.7) * band * bright * 0.75;
	COLOR = color;
}
