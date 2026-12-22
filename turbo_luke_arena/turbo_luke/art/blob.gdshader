shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, skip_vertex_transform;
#include "look.gdshaderinc"
// Soft shadows and pools of coloured light, lying on the ground. COLOR.rgb is light, COLOR.a is shadow.
varying vec2 q;
varying vec4 c;
varying vec3 to;

void vertex() {
	q = UV * 2.0 - 1.0;
	c = COLOR;
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	to = w - CAMERA_POSITION_WORLD;
	VERTEX = (VIEW_MATRIX * vec4(w, 1.0)).xyz;
	// nudged towards the eye, so bumps in the ground don't cut into it
	float l = max(length(VERTEX), 1.0);
	VERTEX *= 1.0 - min(1.0, 0.2 + l * 0.045) / l;
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	float g = max(1.0 - length(q), 0.0);
	float s = g * g * (3.0 - 2.0 * g);
	float far = exp(-length(to) / 420.0);
	ALBEDO = c.rgb * s * s * far;
	ALPHA = c.a * s * far;
}
