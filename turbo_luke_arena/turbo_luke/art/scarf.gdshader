shader_type spatial;
render_mode unshaded, cull_disabled;
#include "look.gdshaderinc"
// Luke's scarf: soft cloth with folds, brighter as it gets hot. UV.x across, UV.y along.
uniform float heat = 0.0;
varying vec3 wp;
varying vec3 wn;

void vertex() {
	wp = VERTEX;
	wn = NORMAL;
}

void fragment() {
	vec3 to = wp - CAMERA_POSITION_WORLD;
	vec3 v = -normalize(to);
	vec3 n = normalize(wn);
	n *= sign(dot(n, v));
	float fold = sin(UV.x * 9.0 + UV.y * 5.0) * 0.5 + 0.5;
	vec3 alb = mix(vec3(0.05, 0.62, 0.62), vec3(0.16, 0.92, 0.85), 0.45 + fold * 0.55);
	alb = mix(alb, vec3(1.0, 0.95, 0.85), smoothstep(0.90, 0.94, UV.y) * (1.0 - smoothstep(0.965, 0.975, UV.y)));
	vec3 c = airbrush(alb, n, v, 0.35, 1.0, vec3(0.55, 1.0, 0.95));
	c = mix(c, alb, 0.45); // always bright enough to follow
	c += vec3(0.25, 0.9, 0.85) * heat * 0.35;
	ALBEDO = finish(c);
}
