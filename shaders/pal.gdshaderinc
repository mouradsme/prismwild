uniform sampler2D pal : filter_nearest, repeat_disable;

vec3 pal_at(int i) {
	return texelFetch(pal, ivec2(i, 0), 0).rgb;
}
vec3 pal_shadow(int i) {
	return texelFetch(pal, ivec2(i, 2), 0).rgb;
}
vec3 sun_direction() { return normalize(texelFetch(pal, ivec2(0, 1), 0).rgb * 2.0 - 1.0); }
vec3 fog_info() { return texelFetch(pal, ivec2(1, 1), 0).rgb * vec3(512.0, 512.0, 1.0); }
