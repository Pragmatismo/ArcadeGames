shader_type spatial;
render_mode unshaded, cull_disabled;
#include "look.gdshaderinc"
// The curved walls: the edge of the arena, bowls and half-pipes. UV is metres along and metres up.
uniform sampler2D grain : filter_linear_mipmap_anisotropic, repeat_enable, hint_default_black;
uniform vec3 low_c = vec3(0.17, 0.06, 0.30);
uniform vec3 high_c = vec3(0.62, 0.16, 0.50);
uniform vec3 zig_c = vec3(0.21, 0.90, 0.84);
uniform float lip = 31.0;
uniform float zigzag = 1.0;
uniform float is_door = 0.0;
uniform float zig_at = 0.60;
uniform float zig_high = 5.0;
uniform float zig_long = 26.0;
varying vec3 wp;
varying vec3 wn;

float soft_line(float x, float w, float glow) {
	float d = abs(fract(x - 0.5) - 0.5);
	float a = fwidth(x);
	float core = (1.0 - smoothstep(w, w + a * 1.4, d)) * clamp(w * 5.0 / max(a, 0.0001), 0.0, 1.0);
	return core + exp(-d / glow) * 0.30 * clamp(glow * 3.0 / max(a, 0.0001), 0.0, 1.0);
}

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}

void fragment() {
	vec3 to = wp - CAMERA_POSITION_WORLD;
	float l = length(to);
	vec3 v = -to / l;
	vec3 n = normalize(wn);
	n *= sign(dot(n, v));
	float h = clamp(UV.y / lip, 0.0, 1.0);
	vec4 gr = texture(grain, UV * vec2(0.021, 0.034));
	vec3 c = mix(low_c, high_c, h * h * 0.85 + gr.r * 0.22);
	float day = smoothstep(-0.2, 0.9, dot(n, SUN));
	c = mix(c, mix(high_c, sky_low, 0.6), day * 0.42);
	vec3 r = reflect(-v, normalize(n + vec3(gr.g - 0.5, 0.0, gr.b - 0.5) * 0.10));
	r.y = abs(r.y);
	float f = pow(1.0 - clamp(dot(n, v), 0.0, 1.0), 3.0);
	c = mix(c, sky_soft(r), 0.06 + f * 0.50);
	c += shade_c * soft_line(UV.y / 6.0, 0.012, 0.03) * 0.75;
	c = mix(c, grid_c, clamp(soft_line(UV.x / 20.0, 0.0055, 0.022) * 0.62, 0.0, 0.9));

	// one bold zigzag: this is the edge of the world, turn round here
	float z = abs(fract(UV.x / zig_long) - 0.5) * 2.0;
	float band = abs(UV.y - lip * zig_at - z * zig_high);
	c = mix(c, zig_c, (1.0 - smoothstep(0.42, 0.60, band)) * zigzag * 0.95);
	c += zig_c * exp(-band * 0.9) * 0.20 * zigzag;
	float band2 = abs(UV.y - lip * zig_at - z * zig_high + 2.1);
	c = mix(c, grid_c, (1.0 - smoothstep(0.16, 0.30, band2)) * zigzag * 0.85);

	// the lip: jump from here
	float le = lip - UV.y;
	c = mix(c, vec3(1.0, 0.82, 0.32), 1.0 - smoothstep(1.05, 1.20, le));
	c += vec3(1.0, 0.62, 0.20) * exp(-max(le - 1.1, 0.0) * 0.8) * 0.22;
	if (is_door > 0.5) {
		float k = smoothstep(0.48, 0.52, abs(fract((UV.x + UV.y) / 8.0) - 0.5) * 2.0);
		c = mix(vec3(0.10, 0.05, 0.16), vec3(1.0, 0.76, 0.18), k) * (0.75 + 0.35 * h);
	}
	ALBEDO = finish(hazed(c, to, 0.80));
}
