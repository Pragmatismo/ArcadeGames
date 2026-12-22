shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
// A crackling cable, a whip or a beam. UV.x across, UV.y along. Bright in the middle, coloured at the edges.
instance uniform vec4 tint : source_color = vec4(0.85, 1.0, 0.25, 1.0);
instance uniform float power = 1.0;

void fragment() {
	float a = abs(UV.x - 0.5) * 2.0;
	float core = 1.0 - smoothstep(0.16, 0.42, a);
	ALBEDO = mix(tint.rgb, vec3(1.0), core * 0.9) * (0.9 + 0.5 * power);
	ALPHA = (1.0 - smoothstep(0.55, 1.0, a) * 0.95) * clamp(power, 0.0, 1.0) * tint.a;
}
