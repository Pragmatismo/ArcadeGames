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
uniform float size = 520.0;
uniform float turn = 0.0;
uniform float has_ditch = 0.0;
uniform float has_river = 0.0;
uniform int berm_n = 0;
uniform vec4 berms[10]; // x, z, which way it opens, height
uniform int box_n = 0;
uniform vec4 boxes[6]; // x, z, half width of the top, height
uniform int wave_n = 0;
uniform vec4 waves[4]; // x, z, direction x, direction z
uniform vec4 wave_size[4]; // half length, half width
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
	c = mix(c, zig_c, (1.0 - smoothstep(0.80, 0.92 + fwidth(rr), zd)) * 0.62);
	c += zig_c * exp(-zd * 0.55) * 0.13;

	// how far from the middle of the nearest ditch (the same sums as terrain.gd)
	float an = atan(p.y, p.x);
	float px = fwidth(rr) + fwidth(p.x) * 0.5;
	float rd = size * (0.52 + 0.035 * sin(2.0 * an + 1.0 + turn) + 0.015 * sin(5.0 * an + turn));
	float sd = has_ditch > 0.5 ? abs(rr - rd) : 999.0;
	if (has_river > 0.5 && rr < rd + 60.0) {
		sd = min(sd, abs(p.x - size * 0.055 * sin(p.y / size * 7.0 + turn)) * 0.93);
	}
	// ditch floors run with turbo coolant
	float wetd = (1.0 - smoothstep(9.0, 9.0 + px, sd)) * smoothstep(-ditch * 0.55, -ditch * 0.75, wp.y);
	float shore = (1.0 - smoothstep(0.22, 0.30 + px, abs(sd - 9.0))) * smoothstep(-ditch * 0.55, -ditch * 0.70, wp.y);
	vec4 flow = texture(grain, p * 0.021 + vec2(TIME * 0.035, TIME * 0.05));
	vec4 flow2 = texture(grain, p * 0.034 - vec2(TIME * 0.03, TIME * 0.022));
	float fl = smoothstep(0.42, 0.60, flow.r * 0.5 + flow2.r * 0.5);
	c = mix(c, mix(water_c * 0.38, water_c * 1.15, fl) + mirror * f * 0.5, wetd * 0.92);

	c = mix(c, vec3(0.75, 1.0, 0.98), shore * 0.85);

	// gold on every lip you can jump from
	float gold = abs(sd - 20.0) + 4.0 * (1.0 - smoothstep(lip * 0.45, lip * 0.75, wp.y));
	if (wp.y > 1.9) {
		if (wp.y > 5.0) {
			for (int i = 0; i < berm_n; i++) {
				vec2 d = p - berms[i].xy;
				float off = abs(mod(atan(d.y, d.x) - berms[i].z + 9.4247780, 6.2831853) - 3.1415927);
				gold = min(gold, abs(length(d) - 42.0) + max(off - 1.55, 0.0) * 40.0);
			}
			for (int i = 0; i < box_n; i++) {
				vec2 d = abs(p - boxes[i].xy);
				gold = min(gold, abs(max(d.x, d.y) - boxes[i].z) + step(wp.y, boxes[i].w - 0.7) * 9.0);
			}
		}
		for (int i = 0; i < wave_n; i++) {
			vec2 d = p - waves[i].xy;
			float al = dot(d, waves[i].zw);
			float ac = abs(dot(d, vec2(-waves[i].w, waves[i].z)));
			float span = wave_size[i].x * 0.4;
			float k = abs(fract(al / span + 0.5) - 0.5) * span;
			gold = min(gold, k + step(wave_size[i].x, abs(al)) * 9.0 + max(ac - wave_size[i].y + 7.0, 0.0) * 9.0);
		}
	}
	float gw = 0.34;
	c = mix(c, vec3(1.0, 0.80, 0.28), (1.0 - smoothstep(gw, gw + 0.08 + px * 1.3, gold)) * 0.96);
	c += vec3(1.0, 0.55, 0.16) * exp(-gold * 1.1) * 0.26;

	ALBEDO = finish(hazed(c, to, 0.85));
}
