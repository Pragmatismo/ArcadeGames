shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, skip_vertex_transform;
// The burning trail. Each patch is a few upright tongues that turn to face you, and a glow on the ground.
//   transform: across and up of the ground there | birth, life, random    COLOR.r: tongue / 10 (0 is the ground glow)
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform float clock = 0.0;
uniform float width = 4.0;
uniform float foe = 0.0; // 1 is burning oil: hot pink and violet, so it never looks like Luke's own fire
varying vec2 q;
varying flat vec3 who; // age, random, tongue
varying flat float near_fade;

void vertex() {
	vec3 about = MODEL_MATRIX[2].xyz;
	vec3 back = cross(MODEL_MATRIX[0].xyz, MODEL_MATRIX[1].xyz);
	float t = clock - about.x;
	float age = t / max(about.y, 0.01);
	float kind = floor(COLOR.r * 10.0 + 0.5);
	who = vec3(age, about.z, kind);
	q = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y);
	near_fade = 1.0;
	if (t < 0.0 || age >= 1.0) {
		VERTEX = vec3(0.0, 0.0, 10.0);
	} else {
		vec3 up = MODEL_MATRIX[1].xyz;
		vec3 p = MODEL_MATRIX[3].xyz;
		float grow = smoothstep(0.0, 0.05, age);
		vec3 w;
		if (kind < 0.5) {
			w = p + up * 0.25 + (MODEL_MATRIX[0].xyz * q.x + back * (UV.y * 2.0 - 1.0)) * width * 0.95 * grow;
			VERTEX = (VIEW_MATRIX * vec4(w, 1.0)).xyz;
			VERTEX *= 1.0 - 0.4 / max(length(VERTEX), 1.0);
		} else {
			float s = (kind - 2.0) * 0.27;
			p += MODEL_MATRIX[0].xyz * s * width + back * sin(about.z * 40.0 + kind * 2.0) * 1.2;
			vec3 side = normalize(cross(up, CAMERA_POSITION_WORLD - p));
			float k = 1.0 - age;
			float high = (1.0 + 2.6 * k) * (0.82 + 0.30 * sin(clock * (13.0 + kind * 2.0) + about.z * 30.0)) * grow;
			float wide = width * (0.20 + 0.16 * k);
			w = p + side * q.x * wide + up * (q.y * high - 0.1);
			w += side * sin(clock * 9.0 + about.z * 50.0 + q.y * 3.0) * 0.22 * q.y;
			vec4 c = VIEW_MATRIX * vec4(w, 1.0);
			near_fade = smoothstep(3.0, 7.0, -c.z);
			VERTEX = c.xyz;
		}
	}
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	float age = who.x;
	if (age > 1.0) {
		discard;
	}
	float k = 1.0 - age;
	if (who.z < 0.5) {
		float r = length(vec2(q.x, UV.y * 2.0 - 1.0));
		float g = max(1.0 - r, 0.0);
		float f = 0.8 + 0.2 * sin(clock * 21.0 + who.y * 50.0);
		ALBEDO = mix(vec3(1.0, 0.32, 0.06), vec3(1.0, 0.05, 0.42), foe) * g * g * k * 0.95 * f;
		ALPHA = 0.0;
	} else {
		// a tongue: wide and round at the foot, licking up to a wavering point
		vec2 w = vec2(q.x, q.y);
		float n = texture(grain, vec2(w.x * 0.10 + who.y * 3.0, w.y * 0.13 - clock * 0.62 + who.y * 5.0)).b - 0.5;
		float n2 = texture(grain, vec2(w.x * 0.22 - who.y * 2.0, w.y * 0.24 - clock * 1.05 + who.y)).b - 0.5;
		float lick = n * 1.5 + n2 * 0.8;
		float x = abs(w.x + lick * 0.75 * w.y);
		float girth = sqrt(max(1.0 - w.y, 0.0)) * smoothstep(-0.10, 0.16, w.y) * (0.86 - age * 0.25);
		float d = girth - x + lick * 0.30 * w.y - 0.05;
		float a = smoothstep(0.0, 0.26, d) * smoothstep(0.0, 0.12, w.y);
		float heat = clamp(d * 1.05 + (0.42 - w.y * 0.50) * (0.5 + 0.5 * k), 0.0, 1.0);
		vec3 c = mix(vec3(0.80, 0.06, 0.22), vec3(1.0, 0.36, 0.05), smoothstep(0.10, 0.34, heat));
		c = mix(c, vec3(1.0, 0.80, 0.24), smoothstep(0.34, 0.66, heat));
		c = mix(c, vec3(1.0, 0.98, 0.80), smoothstep(0.70, 1.0, heat));
		c = mix(c, mix(vec3(0.42, 0.0, 0.62), mix(vec3(1.0, 0.04, 0.46), vec3(1.0, 0.72, 0.86), smoothstep(0.45, 0.95, heat)), smoothstep(0.08, 0.40, heat)), foe);
		a *= near_fade * min(k * 3.0, 1.0);
		ALBEDO = c * a;
		ALPHA = a * 0.35;
	}
}
