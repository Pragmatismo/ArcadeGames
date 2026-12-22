// What every surface agrees on: the level's colours, the haze and the big low sun.
// Colours are mixed as you see them on screen; finish() turns them into what the renderer wants.
uniform vec3 sky_low = vec3(1.0, 0.48, 0.30);
uniform vec3 sky_mid = vec3(0.75, 0.15, 0.50);
uniform vec3 sky_top = vec3(0.09, 0.04, 0.25);
uniform vec3 sun_hi = vec3(1.0, 0.89, 0.48);
uniform vec3 sun_lo = vec3(1.0, 0.18, 0.49);
uniform vec3 haze_c = vec3(0.48, 0.16, 0.54); // the air on the side away from the sun
uniform vec3 shade_c = vec3(0.30, 0.16, 0.55); // what shadows lean towards
uniform vec3 grid_c = vec3(1.0, 0.18, 0.62);

const vec3 SUN = vec3(0.0, 0.168, -0.986);

#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
vec3 finish(vec3 c) { return clamp(c, 0.0, 1.0); }
#else
vec3 finish(vec3 c) { return pow(clamp(c, 0.0, 1.0), vec3(2.2)); }
#endif

// The colour of the air on the horizon in a given direction.
vec3 horizon(vec3 d) {
	float s = dot(normalize(d.xz + vec2(0.00001)), vec2(0.0, -1.0)) * 0.5 + 0.5;
	s *= s * s;
	return mix(haze_c, sky_low, s);
}

// Distance washes everything towards the horizon, like an airbrushed backdrop.
vec3 hazed(vec3 c, vec3 to, float strength) {
	float l = length(to);
	float f = 1.0 - exp(-pow(l / 760.0, 1.4) * strength);
	return mix(c, horizon(to), min(f, 0.92));
}

// The sky, blurred, for shiny things to reflect.
vec3 sky_soft(vec3 r) {
	float h = max(r.y, 0.0);
	vec3 c = mix(horizon(r), sky_mid, smoothstep(0.0, 0.30, h));
	c = mix(c, sky_top, smoothstep(0.22, 0.85, h));
	float s = max(dot(r, SUN), 0.0);
	c += sun_lo * pow(s, 10.0) * 0.35 + sun_hi * pow(s, 90.0) * 0.9;
	return c;
}

// Airbrush chrome: bright sky, a hard dark horizon, then the ground glowing back up.
vec3 chrome(vec3 r) {
	vec3 up = mix(mix(sky_low, vec3(1.0), 0.62), mix(sky_mid, vec3(0.75, 0.9, 1.0), 0.30), smoothstep(0.02, 0.42, r.y));
	up = mix(up, sky_top * 1.5 + 0.05, smoothstep(0.38, 0.95, r.y));
	vec3 down = mix(vec3(0.05, 0.03, 0.09), mix(grid_c, sky_low, 0.5) * 0.75, smoothstep(-0.02, -0.75, r.y));
	vec3 c = mix(down, up, smoothstep(-0.035, 0.02, r.y));
	float s = max(dot(r, SUN), 0.0);
	return c + sun_hi * pow(s, 70.0) * 1.4;
}

// Soft-edged light the way an airbrush lays it down: warm where the sun hits, tinted shadow, bright rim.
vec3 airbrush(vec3 alb, vec3 n, vec3 v, float gloss, float ao, vec3 edge) {
	float s = dot(n, SUN);
	float day = smoothstep(-0.30, 0.80, s);
	float up = n.y * 0.5 + 0.5;
	vec3 fill = mix(mix(shade_c, grid_c, 0.35) * 0.55, mix(sky_mid, vec3(1.0), 0.50) * 0.74, up * up * (3.0 - 2.0 * up));
	vec3 c = alb * (fill * ao + mix(sun_hi, vec3(1.0), 0.35) * day * 0.62 * mix(1.0, ao, 0.4));
	// a warm band where light turns to shadow
	float band = day * (1.0 - day) * 4.0;
	c += alb * sky_low * band * 0.16;
	vec3 r = reflect(-v, n);
	float face = clamp(dot(n, v), 0.0, 1.0);
	float f = pow(1.0 - face, 3.0);
	if (gloss > 1.5) {
		c = alb * chrome(r) * mix(0.55, 1.12, ao);
	} else {
		vec3 h = normalize(v + SUN);
		float sp = pow(max(dot(n, h), 0.0), mix(10.0, 160.0, gloss)) * gloss;
		// a strip light overhead, as if it had been photographed for a brochure
		float strip = smoothstep(0.80, 0.90, r.y) * (1.0 - smoothstep(0.955, 0.985, r.y)) * gloss * gloss;
		c = mix(c, sky_soft(r), f * gloss * 0.55);
		c += (sun_hi * sp * 1.1 + vec3(0.85, 0.92, 1.0) * strip * 0.38) * ao;
	}
	c += edge * f * (0.25 + 0.75 * up) * mix(0.5, 1.0, ao);
	return c;
}
