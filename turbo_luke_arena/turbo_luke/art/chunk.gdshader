shader_type spatial;
render_mode unshaded, cull_disabled, skip_vertex_transform;
#include "look.gdshaderinc"
// Solid bits flying off things. Same bookkeeping as sprite.gdshader, except:
//   INSTANCE_CUSTOM.w  0 painted metal, 1 glowing glass
uniform float clock = 0.0;
varying vec3 wp;
varying vec3 wn;
varying flat vec4 tint;
varying flat float glass;
varying flat float age;

vec3 spin(vec3 v, vec3 k, float a) {
	return v * cos(a) + cross(k, v) * sin(a) + k * dot(k, v) * (1.0 - cos(a));
}

void vertex() {
	vec3 vel = MODEL_MATRIX[0].xyz;
	vec3 a = MODEL_MATRIX[1].xyz;
	vec3 b = MODEL_MATRIX[2].xyz;
	vec3 p = MODEL_MATRIX[3].xyz;
	float t = clock - b.x;
	age = t / max(INSTANCE_CUSTOM.y, 0.001);
	float rnd = INSTANCE_CUSTOM.z;
	tint = COLOR;
	glass = INSTANCE_CUSTOM.w;
	if (t < 0.0 || age >= 1.0) {
		VERTEX = vec3(0.0, 0.0, 10.0);
	} else {
		float g = a.z;
		vec3 at = p + vel * t;
		at.y -= 0.5 * g * t * t;
		float floor_y = p.y - b.z + a.x * 0.4;
		float turns = t * (6.0 + rnd * 12.0);
		if (at.y < floor_y) {
			float h = max(p.y - floor_y, 0.0);
			float t1 = (vel.y + sqrt(max(vel.y * vel.y + 2.0 * g * h, 0.0))) / max(g, 0.1);
			float vy = abs(vel.y - g * t1) * 0.40;
			float t2 = t - t1;
			float y2 = vy * t2 - 0.5 * g * t2 * t2;
			if (y2 < 0.0) {
				float t3 = max(t2 - 2.0 * vy / max(g, 0.1), 0.0);
				float v3 = vy * 0.35;
				y2 = max(v3 * t3 - 0.5 * g * t3 * t3, 0.0);
				turns -= t3 * 4.0;
			}
			at.y = floor_y + y2;
			at.xz -= vel.xz * max(t2, 0.0) * 0.5;
		}
		vec3 axis = normalize(vec3(sin(rnd * 40.0), cos(rnd * 71.0), sin(rnd * 97.0) + 0.2));
		float size = a.x * smoothstep(1.0, 0.75, age);
		vec3 shape = vec3(0.6 + 0.7 * fract(rnd * 13.0), 0.35 + 0.5 * fract(rnd * 29.0), 0.7 + 0.6 * fract(rnd * 53.0));
		wn = spin(NORMAL, axis, turns);
		wp = at + spin(VERTEX * shape * size, axis, turns);
		vec4 v = VIEW_MATRIX * vec4(wp, 1.0);
		// keep clear of the lens
		if (-v.z < 4.0) {
			v = vec4(0.0, 0.0, 10.0, 1.0);
		}
		VERTEX = v.xyz;
	}
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	vec3 to = wp - CAMERA_POSITION_WORLD;
	vec3 v = -normalize(to);
	vec3 n = normalize(wn);
	n *= sign(dot(n, v));
	vec3 c = airbrush(tint.rgb, n, v, 0.7, 1.0, sky_low);
	vec3 r = reflect(-v, n);
	vec3 gl = tint.rgb * 0.75 + sky_soft(r) * 0.45 + pow(max(dot(r, SUN), 0.0), 6.0);
	ALBEDO = finish(hazed(mix(c, gl, glass), to, 0.85));
}
