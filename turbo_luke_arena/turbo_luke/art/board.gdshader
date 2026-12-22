shader_type spatial;
render_mode unshaded, cull_disabled;
#include "look.gdshaderinc"
// Hoardings. The advert is picked by the copy's own number.
uniform sampler2D ads : filter_linear_mipmap_anisotropic;
varying vec3 wp;
varying vec3 wn;
varying flat float which;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	which = floor(INSTANCE_CUSTOM.r * 7.99);
}

void fragment() {
	vec3 to = wp - CAMERA_POSITION_WORLD;
	vec3 n = wn * (FRONT_FACING ? 1.0 : -1.0);
	vec3 c;
	if (abs(UV2.y - 0.9) < 0.02) {
		vec2 cell = vec2(mod(which, 2.0), floor(which * 0.5));
		vec2 q = UV * vec2(0.994, 0.988) + vec2(0.003, 0.006);
		c = texture(ads, (q + cell) / vec2(2.0, 4.0)).rgb;
		c *= 0.92 + 0.16 * (1.0 - UV.y);
	} else {
		c = airbrush(COLOR.rgb, n, -normalize(to), 0.5, 1.0, sky_low);
		c = mix(c, COLOR.rgb * 1.2, UV2.y);
	}
	ALBEDO = finish(hazed(c, to, 0.55));
}
