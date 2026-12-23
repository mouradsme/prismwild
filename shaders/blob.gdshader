shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled, depth_draw_never;
void fragment() {
	float d = length(UV - 0.5) * 2.0;
	ALBEDO = vec3(0.02, 0.02, 0.08);
	ALPHA = (1.0 - smoothstep(0.35, 1.0, d)) * 0.42;
}
