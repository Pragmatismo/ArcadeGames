shader_type canvas_item;
// Laid over the whole picture: streaks at the edges when he's flying, red at the edges when he's hurt,
// and a gentle darkening in the corners that keeps your eye on the road.
uniform float rush = 0.0;
uniform float hurt = 0.0;
uniform float shine = 0.0;

float hash(float n) { return fract(sin(n * 127.1) * 43758.5453); }

void fragment() {
	vec2 p = (UV - vec2(0.5, 0.42)) * vec2(1.78, 1.0);
	float r = length(p);
	if (r < 0.34 && shine < 0.01) {
		discard;
	}
	float a = atan(p.y, p.x);
	float lane = floor(a * 26.0);
	float t = fract(hash(lane) + TIME * (1.6 + hash(lane + 7.0) * 1.4));
	float across = 1.0 - abs(fract(a * 26.0) - 0.5) * 2.0;
	float streak = smoothstep(0.35, 1.0, across) * smoothstep(0.0, 0.25, r - 0.38 - t * 0.5) * (1.0 - smoothstep(0.25, 0.42, r - 0.38 - t * 0.5));
	streak *= step(0.52, hash(lane + 3.0)) * rush * smoothstep(0.42, 0.95, r);
	float corner = smoothstep(0.55, 1.25, r) * 0.34;
	float pain = smoothstep(0.42, 1.0, r) * hurt;
	vec3 c = mix(vec3(0.06, 0.02, 0.14), vec3(0.95, 0.06, 0.25), clamp(pain * 1.6, 0.0, 1.0));
	float al = max(corner, pain * 0.75);
	c = mix(c, vec3(0.92, 0.98, 1.0), streak);
	al = max(al, streak * 0.55);
	COLOR = vec4(mix(c, vec3(0.88, 1.0, 0.98), shine), max(al, shine));
}
