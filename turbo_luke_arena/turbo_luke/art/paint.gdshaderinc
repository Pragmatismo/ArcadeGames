// Everything solid: bikes, riders, props. The models carry their own paint job:
//   COLOR.rgb  colour, COLOR.a  how sheltered the spot is
//   UV         place on the decal sheet (0,0 is plain paint)
//   UV2.x      0 matte to 1 glossy, 2 chrome. Plus 4 for each moving part: 1 front wheel, 2 back wheel, 3 fan
//   UV2.y      0 to 1 lit from within, 1 to 2 glows with heat, 2 to 3 flashes as a warning
#include "look.gdshaderinc"
uniform sampler2D decals : filter_linear_mipmap_anisotropic, hint_default_transparent;
uniform vec3 edge_c = vec3(1.0, 0.62, 0.45); // rim light when nothing else is asked for
uniform float fog = 0.85;

varying vec3 wp;
varying vec3 wn;
varying vec4 own; // heat, flash, tint

#ifdef MANY
varying vec4 hue;
#else
instance uniform float heat = 0.0;
instance uniform float flash = 0.0;
instance uniform vec4 flash_c = vec4(1.0, 1.0, 1.0, 1.0);
instance uniform vec4 rim = vec4(0.0); // team colour, and how much of it
instance uniform vec4 wheels = vec4(0.0); // how far the wheels have rolled, axle height front and back, unused
instance uniform vec4 axles = vec4(0.0); // z of the front axle, z of the back axle, fan turn, unused
#endif

vec2 turn(vec2 p, float a) {
	float s = sin(a);
	float c = cos(a);
	return vec2(p.x * c - p.y * s, p.x * s + p.y * c);
}

#ifdef MANY
float speck(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

// What's on the stacked-up televisions: bars, snow, zigzags, a test card or a sunset.
vec3 telly(vec2 uv, float set) {
	float t = TIME + set * 13.7;
	float show = floor(speck(vec2(set, floor(t * 0.22))) * 5.0);
	vec3 c;
	if (show < 1.0) {
		float b = floor(uv.x * 6.0);
		c = 0.5 + 0.5 * cos(vec3(0.0, 2.1, 4.2) + b * 1.05);
	} else if (show < 2.0) {
		c = vec3(0.35 + 0.55 * speck(floor(uv * vec2(38.0, 28.0)) + floor(t * 18.0))) * vec3(0.85, 0.95, 1.0);
	} else if (show < 3.0) {
		float z = fract(uv.y * 3.0 + abs(fract(uv.x * 3.0) - 0.5) * 1.1 - t * 0.8);
		c = mix(vec3(0.16, 0.05, 0.30), z < 0.66 ? vec3(1.0, 0.18, 0.55) : vec3(0.20, 0.95, 0.88), step(0.33, z));
	} else if (show < 4.0) {
		float r = length((uv - 0.5) * vec2(1.3, 1.0));
		c = mix(vec3(0.13, 0.30, 0.60), vec3(1.0, 0.92, 0.75), step(0.40, r) * step(r, 0.46) + step(r, 0.12));
		c = mix(c, vec3(1.0, 0.75, 0.2), step(abs(uv.y - 0.5), 0.05) * step(r, 0.40));
	} else {
		float r = length((uv - vec2(0.5, 0.52)) * vec2(1.25, 1.0));
		c = mix(vec3(1.0, 0.40, 0.55), vec3(0.25, 0.08, 0.45), uv.y < 0.6 ? 1.0 - uv.y * 1.4 : 1.0);
		c = mix(c, vec3(1.0, 0.85, 0.40), step(r, 0.28) * step(uv.y, 0.62));
		float g = step(0.86, fract((uv.x - 0.5) / max(uv.y - 0.58, 0.02) * 0.9)) + step(0.80, fract(0.35 / max(uv.y - 0.58, 0.02) + t * 1.5));
		c = mix(c, vec3(1.0, 0.25, 0.65), min(g, 1.0) * step(0.62, uv.y));
	}
	c *= 0.86 + 0.14 * sin(uv.y * 120.0);
	vec2 e = abs(uv - 0.5) * 2.0;
	return c * (1.0 - 0.55 * pow(max(e.x, e.y), 6.0)) * 1.12;
}
#endif

void vertex() {
#ifdef MANY
	hue = INSTANCE_CUSTOM;
	own = vec4(0.0);
	#ifdef SPINNER
	float a = TIME * 2.4 + INSTANCE_CUSTOM.r * 6.28;
	VERTEX.xz = turn(VERTEX.xz, a);
	NORMAL.xz = turn(NORMAL.xz, a);
	VERTEX.y += sin(TIME * 2.0 + INSTANCE_CUSTOM.r * 6.28) * 0.18;
	#endif
#else
	own = vec4(heat, flash, 0.0, 0.0);
	float part = floor(UV2.x * 0.25 + 0.01);
	if (part > 0.5 && part < 2.5) {
		vec2 hub = part < 1.5 ? vec2(wheels.y, axles.x) : vec2(wheels.z, axles.y);
		float a = wheels.x / max(hub.x, 0.2);
		VERTEX.yz = turn(VERTEX.yz - hub, a) + hub;
		NORMAL.yz = turn(NORMAL.yz, a);
	} else if (part > 2.5) {
		// fans turn about their own middle, which is kept in UV
		VERTEX.xy = turn(VERTEX.xy - UV * 4.0, axles.z) + UV * 4.0;
		NORMAL.xy = turn(NORMAL.xy, axles.z);
	}
#endif
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 to = wp - CAMERA_POSITION_WORLD;
	vec3 v = -normalize(to);
	vec3 n = normalize(wn);
	n *= FRONT_FACING ? 1.0 : -1.0;
	vec3 alb = COLOR.rgb;
	float part = floor(UV2.x * 0.25 + 0.01);
	float gloss = UV2.x - part * 4.0;
	if (part < 0.5 && UV.x + UV.y > 0.0001 && UV2.y <= 2.0) {
		vec4 dc = texture(decals, UV);
		alb = mix(alb, dc.rgb, dc.a);
		gloss = mix(gloss, 0.6, dc.a);
	}
	vec3 edge = edge_c;
#ifndef MANY
	edge = mix(edge, rim.rgb, rim.a);
#endif
	vec3 c = airbrush(alb, n, v, gloss, COLOR.a, edge);
	float e = UV2.y;
	if (e <= 1.0) {
		c = mix(c, alb * 1.25 + 0.05, e);
	} else if (e <= 2.0) {
		// metal heating up: dull red, orange, gold, white
		float k = own.x * (e - 1.0) * 1.15;
		vec3 hot = mix(vec3(0.75, 0.04, 0.02), vec3(1.0, 0.42, 0.06), smoothstep(0.15, 0.5, k));
		hot = mix(hot, vec3(1.0, 0.88, 0.45), smoothstep(0.45, 0.85, k));
		hot = mix(hot, vec3(1.0), smoothstep(0.85, 1.1, k));
		c = mix(c, hot * (0.70 + 0.38 * clamp(dot(n, v), 0.0, 1.0)), smoothstep(0.02, 0.45, k) * 0.92);
	} else {
#ifdef MANY
		float set = floor(UV.x);
		vec3 r = reflect(-v, n);
		c = telly(vec2(UV.x - set, UV.y), set + floor(hue.r * 60.0)) + vec3(1.0) * smoothstep(0.86, 0.96, r.y) * 0.25;
#else
		c = mix(mix(c, alb * 1.25 + 0.05, e - 2.0), flash_c.rgb * 1.3, own.y);
#endif
	}
#ifndef MANY
	c = mix(c, flash_c.rgb, own.y * flash_c.a * 0.55);
	// the whole bike starts to glow as it cooks
	float cook = smoothstep(0.25, 1.0, own.x) * (e <= 1.0 && e > 0.5 ? 0.0 : 1.0);
	float fr = pow(1.0 - clamp(dot(n, v), 0.0, 1.0), 1.5);
	c += vec3(1.0, 0.30, 0.04) * cook * COOK * (0.35 + fr);
#endif
	ALBEDO = finish(hazed(c, to, fog));
}
