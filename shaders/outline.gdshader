shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled, cull_front;
#include "res://shaders/pal.gdshaderinc"
uniform float width = 0.012;
varying flat vec3 v_c;
void vertex() {
	float d = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
	VERTEX += NORMAL * width * clamp(d * 0.16, 0.6, 2.2) * (1.0 - step(0.2, COLOR.a) * step(COLOR.a, 0.4));
	v_c = pal_at(int(COLOR.r * 255.0 + 0.5)) * pal_at(249) * 0.18;
}
void fragment() { ALBEDO = v_c; }
