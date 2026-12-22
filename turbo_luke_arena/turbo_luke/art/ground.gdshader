shader_type spatial;
render_mode unshaded;
#include "look.gdshaderinc"
// Black glass with a neon grid. The sunset lies along it, so there is always something moving underfoot.
uniform sampler2D grain : filter_linear_mipmap_anisotropic, repeat_enable, hint_default_black;
uniform sampler2D clouds : filter_linear_mipmap, repeat_enable, hint_default_black;
uniform vec3 low_c = vec3(0.05, 0.02, 0.12);
uniform vec3 high_c = vec3(0.17, 0.07, 0.27);
uniform vec3 zig_c = vec3(0.21, 0.90, 0.84);
uniform vec3 water_c = vec3(0.10, 0.75, 0.80);
uniform float ring_r = 447.0;
uniform float zigs = 37.0;
uniform float ditch = 5.0;
uniform float lip = 1.6;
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
	wn = NORMAL;
}

void fragment() {
	vec2 p = wp.xz;
	vec3 to = wp - CAMERA_POSITION_WORLD;
	float l = length(to);
	vec3 v = -to / l;
	vec3 n = normalize(wn);
	vec4 big = texture(grain, p * 0.0041);
	vec4 fine = texture(grain, p * 0.043);
	float tilt = 1.0 - n.y;
	float slope = smoothstep(0.003, 0.06, tilt);

	vec3 c = mix(low_c, high_c, big.r * 0.75 + fine.g * 0.30);
	// slabs: faint seams and slightly different shades, enough to feel the speed
	vec2 slab = floor(p / 5.0);
	float shade = fract(sin(dot(slab, vec2(12.9898, 78.233))) * 43758.5453);
	c *= 0.90 + 0.22 * shade * (1.0 - smoothstep(60.0, 220.0, l));
	float seam = max(soft_line(p.x / 5.0, 0.006, 0.012), soft_line(p.y / 5.0, 0.006, 0.012));
	c += high_c * seam * 0.75 * (1.0 - smoothstep(40.0, 150.0, l));

	// the sunset in the glass
	float wet = smoothstep(0.42, 0.66, big.b + (fine.b - 0.5) * 0.22);
	vec3 rn = normalize(n + vec3(fine.r - 0.5, 0.0, fine.a - 0.5) * mix(0.16, 0.035, wet));
	vec3 r = reflect(-v, rn);
	r.y = abs(r.y);
	float f = pow(1.0 - clamp(dot(n, v), 0.0, 1.0), 3.0);
	vec3 mirror = sky_soft(r);
	vec4 cl = textureLod(clouds, vec2(atan(r.x, r.z) / 6.2831853, 1.0 - pow(asin(clamp(r.y, 0.0, 1.0)) / 1.15, 0.588)), 3.0);
	mirror = mix(mirror, mix(shade_c * 0.7, sun_hi, smoothstep(0.05, 0.7, cl.g)), cl.r * 0.55);
	c = mix(c, mirror, f * mix(0.34, 0.80, wet) * (1.0 - slope * 0.6));

	// slopes catch the light, so you can see them coming
	float day = clamp(dot(n, SUN) * 1.5 + 0.30, 0.0, 1.0);
	c = mix(c, mix(shade_c * 0.62, mix(sky_mid, sky_low, 0.55), day), slope * 0.55);
	c += zig_c * soft_line(wp.y / 1.6, 0.022, 0.05) * slope * 0.22;

	// the grid
	float g = max(soft_line(p.x / 20.0, 0.0055, 0.022), soft_line(p.y / 20.0, 0.0055, 0.022));
	float run = 0.75 + 0.45 * pow(max(sin((p.x + p.y) * 0.045 - TIME * 2.2), 0.0), 12.0);
	c = mix(c, grid_c * 1.05, clamp(g * 0.62 * run, 0.0, 0.92) * (1.0 - 0.45 * smoothstep(120.0, 600.0, l)));

	// the painted zigzag that rings the arena
	float rr = length(p);
	float z = abs(fract(atan(p.y, p.x) * zigs) - 0.5) * 14.0;
	float zd = abs(rr - ring_r - z + 3.5);
	c = mix(c, zig_c, smoothstep(1.35, 0.95, zd) * 0.88);
	c += zig_c * exp(-zd * 0.55) * 0.16;

	// ditch floors run with turbo coolant
	float wetd = smoothstep(-ditch * 0.80, -ditch * 0.97, wp.y);
	vec4 flow = texture(grain, p * 0.021 + vec2(TIME * 0.035, TIME * 0.05));
	vec4 flow2 = texture(grain, p * 0.034 - vec2(TIME * 0.03, TIME * 0.022));
	float fl = smoothstep(0.42, 0.60, flow.r * 0.5 + flow2.r * 0.5);
	c = mix(c, mix(water_c * 0.38, water_c * 1.15, fl) + mirror * f * 0.5, wetd * 0.92);

	// gold on every lip you can jump from
	float crest = smoothstep(lip - 0.50, lip - 0.22, wp.y) * (1.0 - smoothstep(lip + 0.05, lip + 0.35, wp.y));
	c = mix(c, vec3(1.0, 0.80, 0.28), crest * 0.92);

	ALBEDO = finish(hazed(c, to, 0.85));
}
