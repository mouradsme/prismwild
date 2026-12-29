shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled, cull_disabled, depth_draw_never;
#include "res://shaders/pal.gdshaderinc"
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
varying vec3 v_dir;
varying flat vec3 v_sun;
varying flat vec3 v_sd;
varying flat float v_night;
void vertex() {
	v_dir = VERTEX;
	v_sun = pal_at(248);
	v_sd = sun_direction();
	v_night = fog_info().z;
}
void fragment() {
	vec3 d = normalize(v_dir);
	float h = clamp(1.0 - d.y * 1.5, 0.0, 1.0);
	float x = h * h * 4.0;
	int i = int(min(x, 3.0));
	vec3 c = mix(pal_at(251 + i), pal_at(252 + i), smoothstep(0.0, 1.0, x - float(i)));
	float s = dot(d, v_sd);
	c = mix(c, v_sun, smoothstep(0.55, 1.0, s) * 0.35);
	c = mix(c, vec3(1.0), smoothstep(0.9965, 0.9975, s));
	if (d.y > 0.02) {
		vec2 p = d.xz / (d.y + 0.25);
		float n = texture(noise, p * 0.13 + vec2(TIME * 0.0012, 0.0)).r + 0.35 * texture(noise, p * 0.41).r;
		// drawn clouds: a crisp edge, a bright top and one cool shadow tone underneath
		float cloud = smoothstep(0.72, 0.735, n) * smoothstep(0.02, 0.16, d.y);
		float top = smoothstep(0.80, 0.815, n + d.y * 0.05);
		vec3 shade = mix(pal_at(249), pal_at(250), 0.55);
		c = mix(c, mix(shade, mix(v_sun, vec3(1.0), 0.5), 0.35 + 0.65 * top), cloud * (0.93 - 0.3 * v_night));
		// Night: aurora bands read a cycling range.
		if (v_night > 0.01) {
			float a = texture(noise, vec2(p.x * 0.09, 0.4 + p.y * 0.03)).r;
			int k = 192 + int(mod(a * 46.0 + p.y * 1.5, 8.0));
			c += pal_at(k) * smoothstep(0.45, 0.6, a) * (1.0 - smoothstep(0.6, 0.75, a)) * 0.35 * v_night * smoothstep(0.1, 0.4, d.y);
			// one star per grid cell, most cells empty
			vec2 g = p * 26.0;
			vec2 id = floor(g);
			float r = fract(sin(dot(id, vec2(12.9898, 78.233))) * 43758.5453);
			vec2 o = vec2(fract(r * 91.7), fract(r * 37.3)) * 0.6 + 0.2;
			float star = smoothstep(0.13, 0.03, length(fract(g) - o)) * step(0.86, r);
			c += vec3(star * (0.5 + 0.5 * sin(TIME * 2.0 + r * 90.0)) * v_night * (1.0 - cloud) * smoothstep(0.05, 0.3, d.y));
		}
	}
	ALBEDO = c;
}
