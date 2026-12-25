shader_type canvas_item;
// Rama on the title screen. He stands completely still; the picture only gets
// darker when a page is open.

uniform float dim : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec4 color = texture(TEXTURE, UV);
	color.rgb += vec3(1.0, 0.65, 0.3) * 0.022;
	color.rgb = mix(color.rgb, color.rgb * vec3(0.20, 0.22, 0.32), dim);
	COLOR = color;
}
