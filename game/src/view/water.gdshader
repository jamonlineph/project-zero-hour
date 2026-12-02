// Water (terrain pass 2, P4-17) under the fog of war: two drifting ripple
// layers bend the surface normal so the sun glints off it, the color drifts a
// little, and it's slightly see-through, so the wet banks and the bed below
// show at the edges. With no ripples (ripple_strength 0, frozen water in
// winter) it's a still, glossy sheet of ice.
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;

uniform vec4 albedo : source_color = vec4(0.20, 0.32, 0.36, 1.0);
uniform sampler2D fog_texture : filter_linear, repeat_disable;
uniform vec2 fog_size = vec2(128.0, 128.0);
uniform float explored_brightness = 0.45;
uniform float unexplored_brightness = 0.04;
uniform float ripple_strength = 0.35;
uniform float alpha_value = 0.85;

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float hash2(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash2(i), hash2(i + vec2(1.0, 0.0)), u.x),
		mix(hash2(i + vec2(0.0, 1.0)), hash2(i + vec2(1.0, 1.0)), u.x), u.y);
}

float ripples(vec2 p, float t) {
	return value_noise(p * 0.45 + vec2(t * 0.22, t * 0.09)) * 0.65
		+ value_noise(p * 1.3 - vec2(t * 0.15, -t * 0.27)) * 0.35;
}

void fragment() {
	vec2 p = world_pos.xz;
	float e = 0.2;
	float h = ripples(p, TIME);
	float hx = ripples(p + vec2(e, 0.0), TIME);
	float hz = ripples(p + vec2(0.0, e), TIME);
	vec3 n = normalize(vec3(-(hx - h) / e * ripple_strength, 1.0, -(hz - h) / e * ripple_strength));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	float f = texture(fog_texture, world_pos.xz / fog_size).r;
	float light = f < 0.5
		? mix(unexplored_brightness, explored_brightness, f * 2.0)
		: mix(explored_brightness, 1.0, (f - 0.5) * 2.0);
	vec3 c = albedo.rgb * (0.9 + 0.2 * value_noise(p * 0.04 + vec2(TIME * 0.01)));
	ALBEDO = c * light;
	ROUGHNESS = ripple_strength > 0.0 ? 0.18 : 0.08;
	SPECULAR = 0.65 * light;
	ALPHA = alpha_value;
}
