shader_type canvas_item;
uniform vec4 color : source_color = vec4(0.7, 0.05, 0.02, 0.7);
void fragment() {
	float d = distance(UV, vec2(0.5)) * 1.5;
	COLOR = vec4(color.rgb, color.a * smoothstep(0.55, 1.1, d) * COLOR.a);
}
