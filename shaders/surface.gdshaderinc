#include "res://shaders/pal.gdshaderinc"
// Vertex COLOR: r = palette index, g = baked occlusion, b = wind sway, a = glow
uniform vec2 ramp = vec2(-0.05, 0.3);
uniform float up_normal = 0.0;

varying flat vec3 v_sun;
varying flat vec3 v_shade;
varying flat vec3 v_fogc;
varying vec3 v_base;
#ifdef DETAIL
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
varying vec3 v_d; // world x and z, strength on flat ground
#endif
varying vec4 v_l; // ndl, occlusion, glow, fog

void vertex() {
	v_base = pal_at(int(COLOR.r * 255.0 + 0.5));
	v_sun = pal_at(248);
	v_shade = pal_at(249);
	v_fogc = pal_at(250);
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (COLOR.b > 0.0) {
		float s = sin(TIME * 1.6 + wp.x * 0.35 + wp.z * 0.22) + 0.5 * sin(TIME * 3.7 + wp.x * 1.1);
		VERTEX.x += s * COLOR.b * 0.14;
		VERTEX.z += s * COLOR.b * 0.07;
	}
	vec3 n = normalize(mat3(MODEL_MATRIX) * NORMAL);
	n = normalize(mix(n, vec3(0.0, 1.0, 0.0), up_normal));
#ifdef DETAIL
	v_d = vec3(wp.xz, smoothstep(0.7, 0.85, n.y));
#endif
	vec3 fi = fog_info();
	float d = distance(wp.xz, CAMERA_POSITION_WORLD.xz);
	v_l = vec4(dot(n, sun_direction()), COLOR.g, COLOR.a, smoothstep(fi.x, fi.y, d));
}

void fragment() {
	vec3 base = v_base;
#ifdef DETAIL
	// dapples: three flat tones, like brush strokes, from one small texture
	float dn = texture(noise, v_d.xy * 0.045).r * 0.65 + texture(noise, v_d.yx * 0.19).r * 0.35;
	base *= 1.0 + (smoothstep(0.49, 0.505, dn) + smoothstep(0.58, 0.595, dn) - 1.0) * 0.075 * v_d.z;
#endif
#ifdef LIT
	// fog goes through emission so shadowed lights, drawn in a second pass, do not add it twice
	ALBEDO = base * v_l.y * (1.0 - v_l.z) * (1.0 - v_l.w);
	EMISSION = mix(base * v_l.z, v_fogc, v_l.w);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
#else
	vec3 light = mix(v_shade, v_sun, smoothstep(ramp.x, ramp.y, v_l.x)) * v_l.y;
	ALBEDO = mix(base * mix(light, vec3(1.0), v_l.z), v_fogc, v_l.w);
#endif
}
#ifdef LIT
void light() {
	DIFFUSE_LIGHT += mix(v_shade, v_sun, smoothstep(ramp.x, ramp.y, v_l.x) * ATTENUATION);
}
#endif
