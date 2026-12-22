shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, skip_vertex_transform;
// A soft glow round a lamp, always facing you. The transform's scale is its size; COLOR is its colour.
varying vec2 q;
varying vec4 c;

void vertex() {
	q = UV * 2.0 - 1.0;
	c = COLOR;
	float size = length(MODEL_MATRIX[0].xyz);
	vec3 p = (VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0)).xyz;
	float l = max(length(p), 0.1);
	p *= 1.0 - min(size * 0.45, l * 0.3) / l; // in front of the lamp it belongs to
	VERTEX = p + vec3(q.x, -q.y, 0.0) * size;
	c.rgb *= c.a * exp(-l / 520.0);
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	float r = length(q);
	float g = max(1.0 - r, 0.0);
	ALBEDO = c.rgb * (g * g * g * 0.75 + pow(g, 9.0) * 0.8);
}
