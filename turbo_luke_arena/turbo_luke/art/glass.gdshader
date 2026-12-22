shader_type spatial;
render_mode unshaded, cull_back;
#include "look.gdshaderinc"
// Walls of glowing glass bricks. Always pink and orange, whatever the level: that colour means "drive through me".
varying vec3 op;
varying vec3 on;
varying vec3 wp;
varying vec3 wn;
varying flat float high;
varying flat float rnd;

float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

void vertex() {
	high = length(MODEL_MATRIX[1].xyz);
	op = VERTEX * vec3(1.0, high, 1.0);
	on = NORMAL;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	rnd = fract(MODEL_MATRIX[3].x * 0.37 + MODEL_MATRIX[3].z * 0.73);
}

void fragment() {
	vec3 to = wp - CAMERA_POSITION_WORLD;
	vec3 v = -normalize(to);
	vec3 an = abs(on);
	vec2 p = an.y > 0.6 ? op.xz : (an.x > an.z ? op.zy : op.xy);
	vec2 cell = p / vec2(1.09, high / max(floor(high + 0.3), 1.0)) + vec2(0.5 * step(an.x, an.z), 0.0);
	vec2 id = floor(cell);
	vec2 f = fract(cell) - 0.5;
	float px = max(fwidth(cell.x), fwidth(cell.y));
	float edge = max(abs(f.x), abs(f.y));
	float joint = smoothstep(0.455 - px, 0.455 + px, edge);
	float detail = 1.0 - smoothstep(0.12, 0.45, px);
	// each brick is a little pillow with ripples pressed into it
	vec2 lean = sign(f) * pow(abs(f) * 2.0, vec2(5.0)) * 0.9 + f * 0.35 * sin(length(f) * 26.0);
	vec3 t = normalize(cross(vec3(0.0, 1.0, 0.001), wn));
	vec3 n = normalize(wn + (t * lean.x + vec3(0.0, 1.0, 0.0) * lean.y) * 0.75 * detail);
	float up = clamp(op.y / high, 0.0, 1.0);
	vec3 low = vec3(0.86, 0.10, 0.52);
	vec3 top = vec3(1.0, 0.56, 0.24);
	vec3 glow = mix(low, top, up);
	float b = 0.55 + 0.45 * hash(id + rnd * 71.0);
	b *= 0.92 + 0.08 * sin(TIME * 2.0 + rnd * 40.0 + id.x);
	float ring = 0.80 + 0.20 * cos(length(f) * 24.0) * detail;
	vec3 c = glow * b * ring * (1.05 - 0.55 * dot(f, f) * 2.0);
	vec3 r = reflect(-v, n);
	r.y = abs(r.y);
	float fr = pow(1.0 - clamp(dot(n, v), 0.0, 1.0), 2.0);
	c = mix(c, sky_soft(r), 0.16 + fr * 0.45);
	c += sun_hi * pow(max(dot(r, SUN), 0.0), 40.0) * 0.9 + vec3(1.0) * smoothstep(0.80, 0.95, r.y) * 0.18 * detail;
	c = mix(c, vec3(0.20, 0.05, 0.22) + glow * 0.18, joint * 0.85 * detail);
	// a lit rail along the top
	float rail = smoothstep(high - 0.34, high - 0.28, op.y);
	c = mix(c, vec3(1.0, 0.80, 0.42), rail);
	c *= 0.62 + 0.38 * smoothstep(0.0, 1.4, op.y);
	ALBEDO = finish(hazed(c, to, 0.80));
}
