shader_type sky;
#include "look.gdshaderinc"
// The picture has the clouds and stars; the level's colours are mixed in here.
uniform sampler2D clouds : filter_linear, repeat_enable, hint_default_black;
uniform sampler2D ridge : filter_linear, repeat_enable, hint_default_black;
uniform vec3 cloud_lit = vec3(1.0, 0.82, 0.63);
uniform vec3 cloud_dark = vec3(0.33, 0.09, 0.42);
uniform vec3 plain_c = vec3(0.05, 0.02, 0.12);

float line(float x, float w) {
	float d = abs(fract(x - 0.5) - 0.5);
	float a = fwidth(x);
	return (1.0 - smoothstep(w, w + a * 1.5, d)) * clamp(w * 5.0 / max(a, 0.0001), 0.0, 1.0);
}

void sky() {
	vec3 d = EYEDIR;
	float h = max(d.y, 0.0);
	float u = atan(d.x, d.z) / 6.2831853;
	vec3 air = horizon(d);
	vec3 c = mix(air, sky_mid, smoothstep(0.0, 0.26, h));
	c = mix(c, sky_top, smoothstep(0.16, 0.66, h));

	vec3 s = normalize(vec3(0.0, 0.17, -1.0));
	float r = distance(d, s);
	c += sun_lo * exp(-r * 3.0) * 0.42;
	c += sun_hi * exp(-r * 8.5) * 0.30;

	vec4 t = textureLod(clouds, vec2(u, 1.0 - pow(min(asin(h), 1.14) / 1.15, 0.588)), 0.0);
	t.rgb *= 1.0 - smoothstep(0.66, 0.86, h); // clear overhead
	t.a *= 1.0 - smoothstep(0.84, 0.90, h);
	float dark = 1.0 - smoothstep(0.05, 0.40, dot(c, vec3(0.34)));
	c += vec3(0.85, 0.90, 1.0) * t.a * dark * 0.95;
	c += mix(cloud_lit, sky_low, 0.5) * t.b * 0.34 * (1.0 - 0.5 * smoothstep(0.3, 0.8, h));

	// the sun: solid gold at the top, sliced thinner and thinner towards the bottom
	float px = fwidth(r) + 0.0004;
	float disc = 1.0 - smoothstep(0.186 - px, 0.186 + px, r);
	float k = (d.y - 0.17) / 0.186; // -1 at the foot of the disc, 1 at the top
	float cut = fract(k * 5.5 + 0.06);
	float gap = clamp((0.22 - k) * 0.40, 0.0, 0.62);
	float e = fwidth(k * 5.5) + 0.002;
	float slice = k > 0.22 ? 1.0 : smoothstep(gap - e, gap + e, cut);
	vec3 sun = mix(sun_lo, sun_hi, smoothstep(-0.85, 0.55, k));
	c = mix(c, sun, disc * slice);

	// clouds drift across the lower half of it, but never hide it
	float lit = t.g * 1.5;
	vec3 cl = mix(cloud_dark, mix(sky_mid, cloud_lit, 0.62), smoothstep(0.02, 0.55, lit));
	cl = mix(cl, cloud_lit, smoothstep(0.45, 1.15, lit));
	cl = mix(cl, air, exp(-h * 15.0) * 0.72);
	c = mix(c, cl, t.r * mix(0.94, 0.42, disc));

	// a glow along the horizon, then two lines of mountains
	c = mix(c, mix(air, sun_hi, 0.22), exp(-h * 26.0) * 0.62);
	vec2 m = textureLod(ridge, vec2(u, 0.5), 0.0).rg;
	float toward = pow(max(dot(normalize(d.xz), vec2(0.0, -1.0)), 0.0), 3.0);
	float eh = fwidth(d.y) * 0.8 + 0.0003;
	float top1 = 0.016 + m.r * 0.074;
	vec3 far_c = mix(air, cloud_dark, 0.58);
	far_c = mix(far_c, air, smoothstep(top1, 0.0, d.y) * 0.55);
	c = mix(c, far_c, 1.0 - smoothstep(top1 - eh, top1 + eh, d.y));
	float top2 = 0.006 + m.g * 0.046;
	vec3 near_c = mix(cloud_dark, plain_c, 0.62);
	near_c += mix(sky_low, sun_hi, 0.4) * smoothstep(top2 - 0.006, top2, d.y) * (0.16 + 0.6 * toward);
	near_c = mix(near_c, air, smoothstep(top2, -0.012, d.y) * 0.45);
	c = mix(c, near_c, 1.0 - smoothstep(top2 - eh, top2 + eh, d.y));

	// past the arena walls: a neon plain running out to the mountains
	if (d.y < 0.0) {
		float q = (POSITION.y + 6.0) / max(-d.y, 0.0005);
		vec2 p = POSITION.xz + d.xz * q;
		float g = max(line(p.x / 60.0, 0.010), line(p.y / 60.0, 0.010));
		vec3 pl = mix(plain_c, grid_c, g * 0.55);
		c = mix(air, pl, exp(-q / 1500.0) * smoothstep(0.0, -0.02, d.y));
	}
	COLOR = finish(c);
}
