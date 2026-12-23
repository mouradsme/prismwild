shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled, cull_disabled, blend_mix, depth_draw_never;
#include "res://shaders/pal.gdshaderinc"
uniform int first = 208;
uniform float fade = 1.0;
uniform float bands = 8.0;
uniform float strength = 1.0;
// UV.x runs around or along the shape, UV.y from its soft edge (0) to its hot edge (1).
void fragment() {
	int k = int(mod(UV.x * bands + UV.y * 5.0, 8.0));
	ALBEDO = pal_at(first + k) * (1.0 + UV.y * 0.5);
	ALPHA = clamp(UV.y * 1.6, 0.0, 1.0) * smoothstep(1.0 - fade - 0.25, 1.0 - fade + 0.05, UV.y * 0.7 + 0.3) * fade * strength;
}
