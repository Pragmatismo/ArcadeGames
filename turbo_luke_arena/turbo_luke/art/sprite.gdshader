shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, skip_vertex_transform;
#include "look.gdshaderinc"
// Sparks, smoke, fireballs, flashes and shock rings. The game only says where and when each one starts;
// the graphics card works out the rest from the clock.
//   transform columns: velocity | size, growth, gravity | birth, spin, rise above floor    origin: where it starts
//   COLOR: tint    INSTANCE_CUSTOM: drag, life, random 0-1, kind
// kinds: 0 smoke, 1 fireball, 2 flash, 3 spark, 4 shock ring, 5 light on the ground, 6 twinkle
uniform sampler2D puffs : filter_linear_mipmap, hint_default_black;
uniform float clock = 0.0;
uniform vec3 cloud_lit = vec3(1.0, 0.82, 0.63);
uniform vec3 cloud_dark = vec3(0.33, 0.09, 0.42);
varying flat vec4 tint;
varying flat vec4 who; // age 0-1, random, kind, nearness fade
varying vec2 q;

void vertex() {
	vec3 vel = MODEL_MATRIX[0].xyz;
	vec3 a = MODEL_MATRIX[1].xyz;
	vec3 b = MODEL_MATRIX[2].xyz;
	vec3 p = MODEL_MATRIX[3].xyz;
	float t = clock - b.x;
	float drag = INSTANCE_CUSTOM.x;
	float age = t / max(INSTANCE_CUSTOM.y, 0.001);
	float kind = floor(INSTANCE_CUSTOM.w + 0.5);
	float rnd = INSTANCE_CUSTOM.z;
	tint = COLOR;
	q = UV * 2.0 - 1.0;
	if (t < 0.0 || age >= 1.0) {
		VERTEX = vec3(0.0, 0.0, 10.0);
		who = vec4(2.0);
	} else {
		float g = a.z;
		float slow = drag > 0.0 ? (1.0 - exp(-drag * t)) / drag : t;
		vec3 now = vel * exp(-drag * t) - vec3(0.0, g * t, 0.0);
		vec3 at = p + vel * slow;
		at.y -= 0.5 * g * t * t;
		// one bounce off the floor
		float floor_y = p.y - b.z;
		if (g > 0.0 && at.y < floor_y + 0.08) {
			float h = p.y - floor_y;
			float t1 = (vel.y + sqrt(max(vel.y * vel.y + 2.0 * g * h, 0.0))) / g;
			float vy = abs(vel.y - g * t1) * 0.38;
			float t2 = t - t1;
			at.y = floor_y + 0.08 + max(vy * t2 - 0.5 * g * t2 * t2, 0.0);
			at.xz -= vel.xz * max(t2, 0.0) * 0.45;
			now = vec3(vel.x, vy - g * t2, vel.z) * 0.5;
		}
		float size = a.x * (1.0 + a.y * (1.0 - pow(1.0 - age, 2.0)));
		if (kind > 3.5 && kind < 5.5) {
			// lies flat
			vec3 w = at + vec3(q.x, 0.0, q.y) * size;
			VERTEX = (VIEW_MATRIX * vec4(w, 1.0)).xyz;
			VERTEX *= 1.0 - 0.5 / max(length(VERTEX), 1.0);
			who = vec4(age, rnd, kind, 1.0);
		} else {
			vec3 c = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
			vec2 o = vec2(q.x, -q.y);
			if (kind > 2.5 && kind < 3.5) {
				vec3 d = (VIEW_MATRIX * vec4(now, 0.0)).xyz;
				float l = length(d.xy);
				vec2 u = l > 0.01 ? d.xy / l : vec2(0.0, 1.0);
				float far = max(-c.z, 1.0);
				float w = max(size, far * 0.0011);
				float s = min(length(now) * 0.022, 2.6) * (1.0 - age * 0.6) + w;
				c.xy += u * (o.y * s) + vec2(-u.y, u.x) * (o.x * w);
			} else {
				float r = rnd * 6.28 + b.y * t;
				c.xy += vec2(o.x * cos(r) - o.y * sin(r), o.x * sin(r) + o.y * cos(r)) * size;
			}
			VERTEX = c;
			// nothing may drift right in front of the camera and block the view
			who = vec4(age, rnd, kind, smoothstep(size * 0.8 + 1.5, size * 1.6 + 7.0, -c.z));
		}
	}
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	float age = who.x;
	float kind = who.z;
	if (age > 1.0) {
		discard;
	}
	float r = length(q);
	vec3 c = vec3(0.0);
	float a = 0.0;
	if (kind < 1.5) {
		vec2 cell = vec2(floor(fract(who.y * 7.13) * 2.0), floor(fract(who.y * 3.71) * 2.0));
		vec3 t = texture(puffs, (q * 0.49 + 0.5 + cell) * 0.5).rgb;
		if (kind < 0.5) {
			// smoke: dark, sunlit from above, thinning as it goes
			float body = t.r * smoothstep(age * 1.15 - 0.25, age * 1.15 + 0.30, t.b + 0.18);
			a = body * tint.a * smoothstep(0.0, 0.08, age) * (1.0 - age * age);
			c = mix(tint.rgb * 0.62, mix(tint.rgb, cloud_lit, 0.55), smoothstep(0.30, 0.85, t.g));
			c *= a;
		} else {
			// fire: white heart, gold, orange, crimson, then soot
			float burn = smoothstep(age * 1.30 - 0.42, age * 1.30 + 0.10, t.b);
			float body = t.r * burn;
			float heat = clamp((1.0 - age) * 1.25 * (0.45 + 0.75 * t.b) + (t.g - 0.5) * 0.30, 0.0, 1.0);
			vec3 f = mix(vec3(0.10, 0.03, 0.14), vec3(0.72, 0.05, 0.16), smoothstep(0.05, 0.22, heat));
			f = mix(f, vec3(1.0, 0.36, 0.06), smoothstep(0.18, 0.42, heat));
			f = mix(f, vec3(1.0, 0.78, 0.22), smoothstep(0.40, 0.66, heat));
			f = mix(f, vec3(1.0, 0.98, 0.82), smoothstep(0.66, 0.92, heat));
			f = mix(f, tint.rgb, 0.16);
			a = body * (1.0 - smoothstep(0.72, 1.0, age));
			c = f * a;
			a *= mix(0.92, 0.55, smoothstep(0.35, 0.9, heat));
		}
	} else if (kind < 2.5) {
		float g = max(1.0 - r, 0.0);
		float ray = 0.75 + 0.25 * sin(atan(q.y, q.x) * 7.0 + who.y * 20.0);
		c = (tint.rgb * g * g * ray + vec3(1.0) * pow(g, 6.0)) * (1.0 - age) * tint.a;
	} else if (kind < 3.5) {
		float g = max(1.0 - abs(q.x), 0.0) * max(1.0 - q.y * q.y, 0.0);
		c = mix(tint.rgb, vec3(1.0), g * 0.75) * g * tint.a * (1.0 - age * age);
	} else if (kind < 4.5) {
		float g = smoothstep(0.84, 0.95, r) * (1.0 - smoothstep(0.95, 1.0, r));
		c = tint.rgb * g * tint.a * (1.0 - age) * (1.0 - age);
	} else if (kind < 5.5) {
		float g = max(1.0 - r, 0.0);
		c = tint.rgb * g * g * tint.a * (1.0 - age);
	} else {
		float star = max(1.0 - abs(q.x) * 9.0, 0.0) * max(1.0 - abs(q.y), 0.0) + max(1.0 - abs(q.y) * 9.0, 0.0) * max(1.0 - abs(q.x), 0.0);
		c = (tint.rgb * max(1.0 - r, 0.0) * 0.45 + vec3(1.0) * star) * sin(age * 3.1416) * tint.a;
	}
	ALBEDO = c * who.w;
	ALPHA = a * who.w;
}
