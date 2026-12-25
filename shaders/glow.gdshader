shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
// Soft light for flames, arrow trails, pick-ups and sunbeams.
uniform vec3 color : source_color = vec3(1.0, 0.7, 0.3);
uniform float strength = 1.0;
uniform float flicker = 0.0;
uniform bool billboard = false;
uniform bool beam = false;
instance uniform vec4 tint : source_color = vec4(1.0);

void vertex() {
	if (billboard) {
		float s = length(MODEL_MATRIX[0].xyz);
		MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * s, INV_VIEW_MATRIX[1] * s, INV_VIEW_MATRIX[2] * s, MODEL_MATRIX[3]);
	}
}

void fragment() {
	float shape;
	if (beam) {
		shape = (1.0 - abs(UV.x * 2.0 - 1.0)) * smoothstep(0.0, 0.25, UV.y) * smoothstep(1.0, 0.3, UV.y);
	} else {
		shape = pow(clamp(1.0 - length(UV * 2.0 - 1.0), 0.0, 1.0), 1.8);
	}
	float wave = 1.0 + flicker * (sin(TIME * 11.0) * 0.5 + sin(TIME * 17.3) * 0.5);
	ALBEDO = color * tint.rgb * strength * wave;
	ALPHA = clamp(shape * wave, 0.0, 1.0);
}
