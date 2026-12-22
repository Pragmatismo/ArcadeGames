shader_type spatial;
render_mode unshaded, cull_back;
#include "look.gdshaderinc"
// The skyline past the arena walls: dark towers with a few people still up.
uniform vec3 cloud_dark = vec3(0.33, 0.09, 0.42);
uniform vec3 zig_c = vec3(0.21, 0.90, 0.84);
varying vec3 op;
varying vec3 on;
varying vec3 wp;
varying vec3 wn;
varying flat vec3 size;
varying flat float rnd;
varying vec2 own;
varying vec3 col;

float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

void vertex() {
	size = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	op = VERTEX * size;
	on = NORMAL;
	own = UV2;
	col = COLOR.rgb;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	rnd = INSTANCE_CUSTOM.r;
}

void fragment() {
	vec3 to = wp - CAMERA_POSITION_WORLD;
	float day = clamp(dot(wn, SUN), 0.0, 1.0);
	vec3 c = mix(cloud_dark * 0.42, cloud_dark * 0.75 + sky_low * 0.20, day);
	c = mix(c * 0.7, c, clamp(op.y / 40.0, 0.0, 1.0));
	if (own.y > 0.5) {
		c = col * (0.8 + 0.3 * sin(TIME * 2.0 + rnd * 20.0));
	} else if (abs(on.y) < 0.5) {
		float across = abs(on.x) > 0.5 ? op.z : op.x;
		vec2 w = vec2(across, op.y) / vec2(2.6 + rnd * 1.6, 3.4);
		vec2 id = floor(w);
		vec2 f = abs(fract(w) - 0.5);
		float px = max(fwidth(w.x), fwidth(w.y));
		float pane = smoothstep(0.36 + px, 0.30 - px, f.x) * smoothstep(0.34 + px, 0.26 - px, f.y);
		float h = hash(id + rnd * 91.0 + floor(on.xz * 3.0));
		float lit = step(0.70 - 0.25 * hash(vec2(id.y, rnd)), h);
		vec3 lamp = h > 0.93 ? vec3(0.45, 1.0, 0.95) : (h > 0.86 ? vec3(1.0, 0.45, 0.75) : vec3(1.0, 0.80, 0.42));
		float blur = smoothstep(0.25, 0.8, px);
		c += lamp * mix(pane * lit * (0.45 + 0.55 * fract(h * 17.0)), 0.10, blur) * 0.85;
		// a line of neon near the roof
		float neon = abs(op.y - size.y * (0.70 + 0.02 * floor(rnd * 9.0)));
		c += mix(grid_c, zig_c, step(0.5, fract(rnd * 7.0))) * (1.0 - smoothstep(0.35, 0.8, neon)) * step(0.55, fract(rnd * 13.0));
	}
	ALBEDO = finish(hazed(c, to, 1.05));
}
