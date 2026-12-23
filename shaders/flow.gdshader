shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled, cull_disabled;
#include "res://shaders/pal.gdshaderinc"
// Ribbons and pools whose pattern index runs along UV.y; cycling makes them flow.
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform int first = 160;
uniform float bands = 1.6;
uniform float glow = 0.0;
varying float v_fog;
varying flat vec3 v_light;
varying flat vec3 v_fogc;
void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 fi = fog_info();
	v_fog = smoothstep(fi.x, fi.y, distance(wp.xz, CAMERA_POSITION_WORLD.xz));
	v_light = mix(mix(pal_at(249), pal_at(248), 0.8), vec3(1.0), glow);
	v_fogc = pal_at(250);
}
void fragment() {
	float n = texture(noise, vec2(UV.x * 0.32, UV.y * 0.03)).r;
	float n2 = texture(noise, vec2(UV.x * 0.09 + 0.3, UV.y * 0.02)).r;
	int k = int(mod(UV.y * bands + n * 14.0 + n2 * 14.0, 16.0));
	vec3 c = pal_at(first + k);
	ALBEDO = mix(c * v_light, v_fogc, v_fog * (1.0 - glow * 0.5));
}
