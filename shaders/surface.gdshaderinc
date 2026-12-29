#include "res://shaders/pal.gdshaderinc"
// Vertex COLOR: r = palette index, g = baked occlusion, b = wind sway (surface kind on characters), a = glow
uniform vec2 ramp = vec2(-0.05, 0.3);
uniform float up_normal = 0.0;

varying flat vec3 v_sun;
varying flat vec3 v_fogc;
varying vec3 v_base;
varying vec3 v_dark;
#ifdef DETAIL
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
varying vec3 v_d; // world x and z, strength on flat ground
#endif
#ifdef CHARACTER
varying vec3 v_c; // facing away from camera, normal height, kind
#endif
varying vec4 v_l; // ndl, occlusion, glow, fog

void vertex() {
	int idx = int(COLOR.r * 255.0 + 0.5);
	v_base = pal_at(idx);
	v_dark = pal_shadow(idx);
	v_sun = pal_at(248);
	v_fogc = pal_at(250);
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
#ifndef CHARACTER
	if (COLOR.b > 0.0) {
		float s = sin(TIME * 1.6 + wp.x * 0.35 + wp.z * 0.22) + 0.5 * sin(TIME * 3.7 + wp.x * 1.1);
		VERTEX.x += s * COLOR.b * 0.14;
		VERTEX.z += s * COLOR.b * 0.07;
	}
#endif
	vec3 n = normalize(mat3(MODEL_MATRIX) * NORMAL);
#ifdef CHARACTER
	v_c = vec3(1.0 - max(dot(n, normalize(CAMERA_POSITION_WORLD - wp)), 0.0), n.y, COLOR.b);
#endif
	n = normalize(mix(n, vec3(0.0, 1.0, 0.0), up_normal));
#ifdef DETAIL
	v_d = vec3(wp.xz, smoothstep(0.7, 0.85, n.y));
#endif
	vec3 fi = fog_info();
	float d = distance(wp.xz, CAMERA_POSITION_WORLD.xz);
	v_l = vec4(dot(n, sun_direction()), COLOR.g, COLOR.a, smoothstep(fi.x, fi.y, d));
}

void fragment() {
	float dap = 1.0;
#ifdef DETAIL
	// dapples: three flat tones, like brush strokes, from one small texture
	float dn = texture(noise, v_d.xy * 0.045).r * 0.65 + texture(noise, v_d.yx * 0.19).r * 0.35;
	dap += (smoothstep(0.49, 0.505, dn) + smoothstep(0.58, 0.595, dn) - 1.0) * 0.075 * v_d.z;
#endif
	// two tones: the colour, and its own shadow tone from the palette
	float lit = smoothstep(ramp.x, ramp.y, v_l.x);
#ifdef LIT
	// fog goes through emission so shadowed lights, drawn in a second pass, do not add it twice
	ALBEDO = vec3(dap * v_l.y * (1.0 - v_l.z) * (1.0 - v_l.w));
	EMISSION = mix(v_base * v_l.z, v_fogc, v_l.w);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
#else
#ifdef CHARACTER
	float skin = step(0.2, v_c.z) * step(v_c.z, 0.3);
	float hair = step(0.45, v_c.z) * step(v_c.z, 0.55);
	float flat_detail = step(0.7, v_c.z);
	// faces keep most of their light, as drawn faces do
	lit = mix(lit, smoothstep(-0.8, -0.62, v_l.x), skin);
	lit = max(lit, flat_detail * 0.9);
	vec3 col = mix(v_dark, v_base, lit);
	// the band of light across the hair, and a rim on the lit side
	float band = hair * smoothstep(0.40, 0.44, v_c.y) * (1.0 - smoothstep(0.60, 0.64, v_c.y)) * step(v_c.x, 0.62);
	col += band * (v_base * 0.4 + 0.14) * (0.35 + 0.65 * lit);
	float rim = smoothstep(0.8, 0.86, v_c.x) * lit * (1.0 - flat_detail) * (1.0 - skin);
	col += rim * (v_base * 0.2 + 0.07);
#else
	vec3 col = mix(v_dark, v_base, lit);
#endif
	col *= v_sun * v_l.y * dap;
	col = mix(col, v_base, v_l.z);
	ALBEDO = mix(col, v_fogc, v_l.w);
#endif
}
#ifdef LIT
void light() {
	DIFFUSE_LIGHT += mix(v_dark, v_base, smoothstep(ramp.x, ramp.y, v_l.x) * ATTENUATION) * v_sun;
}
#endif
