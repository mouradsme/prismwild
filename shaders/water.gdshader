shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;
#include "res://shaders/pal.gdshaderinc"
// UV.x = water depth. Bands follow depth, so cycling makes waves roll toward the shore.
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform int first = 160;
varying vec3 v_wp;
varying float v_fog;
varying flat vec3 v_light;
varying flat vec3 v_fogc;
varying flat vec3 v_deep;

void vertex() {
	v_wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 fi = fog_info();
	v_fog = smoothstep(fi.x, fi.y * 1.15, distance(v_wp.xz, CAMERA_POSITION_WORLD.xz));
	v_light = mix(pal_at(249), pal_at(248), 0.8);
	v_fogc = pal_at(250);
	v_deep = pal_at(100);
}

void fragment() {
	float n = texture(noise, v_wp.xz * 0.021).r;
	float n2 = texture(noise, v_wp.zx * 0.057).r;
	float depth = UV.x;
	float phase = depth * 5.5 + n * 34.0 + n2 * 9.0;
	int k = int(mod(phase, 16.0));
	vec3 c = pal_at(first + k);
	float deep = smoothstep(0.4, 5.0, depth);
	c = mix(c, mix(v_deep, c, 0.32), deep);
	// A bright lip where the water meets land.
	c = mix(pal_at(1), c, smoothstep(0.02, 0.16 + 0.12 * n2, depth));
	ALBEDO = mix(c * v_light, v_fogc, v_fog);
}
