shader_type canvas_item;
// The backdrop behind a talking head: airbrushed fade, halftone dots, neon zigzags sliding past.
uniform vec3 deep = vec3(0.10, 0.04, 0.26);
uniform vec3 glow = vec3(0.86, 0.16, 0.55);
uniform vec3 line_c = vec3(0.21, 0.95, 0.87);
uniform vec2 heart = vec2(0.68, 0.42);
uniform float clock = 0.0;
uniform float ratio = 1.7778;

void fragment() {
	vec2 p = vec2(UV.x * ratio, UV.y);
	vec2 h = vec2(heart.x * ratio, heart.y);
	float r = length(p - h);
	vec3 c = mix(glow, deep, smoothstep(0.05, 0.95, r));
	c += vec3(1.0, 0.75, 0.45) * exp(-r * 5.0) * 0.35;
	// rays turning slowly behind them
	float a = atan(p.y - h.y, p.x - h.x);
	c += glow * 0.16 * smoothstep(0.46, 0.54, abs(fract(a * 2.2282 + clock * 0.05) - 0.5) * 2.0) * smoothstep(0.1, 0.5, r);
	// dots that swell towards the edges
	vec2 q = mat2(vec2(0.7071, 0.7071), vec2(-0.7071, 0.7071)) * p * 58.0;
	float d = length(fract(q) - 0.5);
	float size = clamp((r - 0.35) * 0.62, 0.0, 0.46);
	c = mix(c, deep * 0.55, (1.0 - smoothstep(size - 0.06, size + 0.06, d)) * 0.55 * step(0.01, size));
	// three neon zigzags
	for (int i = 0; i < 3; i++) {
		float y = 0.16 + float(i) * 0.05 + 0.60 * step(1.5, float(i));
		float z = y + abs(fract(p.x * 1.6 + clock * (0.35 - 0.12 * float(i)) + float(i) * 0.3) - 0.5) * 0.12 + (p.x - 0.8) * -0.10;
		float e = abs(p.y - z);
		vec3 lc = i == 1 ? vec3(1.0, 0.20, 0.58) : line_c;
		c = mix(c, lc, 1.0 - smoothstep(0.006, 0.009, e));
		c += lc * exp(-e * 62.0) * 0.22;
	}
	COLOR = vec4(c, 1.0);
}
