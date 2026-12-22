shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;
// The flame out of a jet: a white-hot core with shock diamonds, fading to colour at the edge.
// The cone runs from 0 at the nozzle to 1 at the tip along z; the game stretches it.
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
instance uniform float heat = 0.0;
instance uniform float push = 0.0;
instance uniform float reach = 1.0;
varying float along;
varying vec3 wn;
varying vec3 vv;

void vertex() {
	along = VERTEX.z;
	float wob = sin(TIME * 61.0 + along * 9.0) * 0.05 * along;
	VERTEX.xy *= 1.0 + 0.12 * sin(TIME * 47.0 + along * 14.0) * along;
	VERTEX.x += wob;
	VERTEX.y += cos(TIME * 53.0 + along * 7.0) * 0.05 * along;
	VERTEX.z *= reach * (0.92 + 0.12 * sin(TIME * 71.0));
	wn = (MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	vv = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float f = abs(dot(normalize(wn), normalize(vv)));
	float n = texture(grain, vec2(UV.x * 1.5, along * 0.35 - TIME * 2.3)).r;
	float body = pow(f, mix(2.6, 1.5, along)) * (1.0 - smoothstep(0.35, 1.0, along + (n - 0.5) * 0.7));
	vec3 cold = vec3(0.10, 0.72, 1.0);
	vec3 warm = vec3(1.0, 0.45, 0.08);
	vec3 hot = vec3(1.0, 0.16, 0.42);
	vec3 c = mix(cold, warm, smoothstep(0.18, 0.55, heat));
	c = mix(c, hot, smoothstep(0.72, 1.0, heat) * (0.35 + 0.65 * along));
	float diamonds = pow(0.5 + 0.5 * cos((along * reach * 5.4 - 0.4) * 1.6), 6.0) * (1.0 - along) * push;
	float core = pow(f, 7.0) * (1.0 - smoothstep(0.05, 0.62, along));
	c = c * body * 1.25 + vec3(1.0, 0.96, 0.86) * (core * 0.95 + diamonds * f * f * 0.75);
	ALBEDO = c;
}
