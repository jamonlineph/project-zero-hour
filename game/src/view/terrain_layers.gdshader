// Terrain ground layers (P4-17) under the fog of war (P1-27).
// The ground is the biome's base layer (grass, sand or snow), with dirt, rock
// and road mixed in per vertex (TerrainLayers): COLOR = (dirt, rock, road,
// wet), UV = (ground patch weight, patch index), UV2 = road coordinates
// (across, 0..1 from edge to edge; along, in road widths). Rock is projected
// from three sides so cliffs don't smear. Every layer is sampled at two scales
// mixed by slow noise, so the tiles don't show. FogOfWar feeds the fog the
// same way as fog_terrain.gdshader.
shader_type spatial;
render_mode specular_disabled;

uniform vec4 albedo : source_color = vec4(1.0);   // set by FogOfWar.make_material; unused here
uniform sampler2D fog_texture : filter_linear, repeat_disable;
uniform vec2 fog_size = vec2(128.0, 128.0);
uniform float explored_brightness = 0.45;
uniform float unexplored_brightness = 0.04;

uniform sampler2D base_layer : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D dirt_layer : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D rock_layer : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D road_layer : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 base_tint = vec3(1.0);
uniform vec3 dirt_tint = vec3(1.0);
uniform vec3 rock_tint = vec3(1.0);
uniform vec3 road_tint = vec3(1.0);
uniform vec3 wet_color : source_color = vec3(0.30, 0.27, 0.20);
uniform float tile_m = 8.0;
uniform vec4 patch_colors[4];

varying vec3 world_pos;
varying vec3 world_normal;
varying vec4 weights;
varying vec2 road_uv;
varying vec2 patch_info;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	weights = COLOR;
	road_uv = UV2;
	patch_info = UV;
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

// A layer at two scales, mixed by slow noise, so the repeat doesn't show.
vec3 layer(sampler2D tex, vec2 p) {
	vec3 a = texture(tex, p / tile_m).rgb;
	vec3 b = texture(tex, p / (tile_m * 2.7) + vec2(0.31, 0.67)).rgb;
	return mix(a, b, 0.2 + 0.5 * value_noise(p * 0.045));
}

// Rock projected from the three axes, weighted by the surface's facing.
vec3 rock(vec3 p, vec3 n) {
	vec3 w = pow(abs(n), vec3(4.0));
	w /= (w.x + w.y + w.z);
	return texture(rock_layer, p.zy / tile_m).rgb * w.x
		+ texture(rock_layer, p.xz / tile_m).rgb * w.y
		+ texture(rock_layer, p.xy / tile_m).rgb * w.z;
}

void fragment() {
	vec2 p = world_pos.xz;
	vec3 base = layer(base_layer, p);
	vec3 c = base * base_tint;
	c = mix(c, layer(dirt_layer, p) * dirt_tint, clamp(weights.r, 0.0, 1.0));
	c = mix(c, rock(world_pos, normalize(world_normal)) * rock_tint, clamp(weights.g, 0.0, 1.0));
	if (weights.b > 0.001) {
		vec3 road = texture(road_layer, vec2(road_uv.x, road_uv.y * 0.5)).rgb * road_tint;
		c = mix(c, road, smoothstep(0.3, 0.7, weights.b));   // a crisp edge, not a 2 m smear
	}
	if (weights.a > 0.001) {   // banks: darker, wet earth
		c = mix(c, wet_color * (0.8 + 0.4 * value_noise(p * 0.7)), clamp(weights.a, 0.0, 1.0) * 0.85);
	}
	if (patch_info.x > 0.001) {   // a ground patch (a salt flat): its color over the base's grain
		float grain = dot(base, vec3(0.33));
		vec3 pc = patch_colors[int(clamp(patch_info.y + 0.5, 0.0, 3.0))].rgb * (0.8 + 0.4 * grain);
		c = mix(c, pc, clamp(patch_info.x, 0.0, 1.0) * 0.85);
	}
	c *= 0.9 + 0.2 * value_noise(p * 0.02);   // broad light and dark swathes
	float f = texture(fog_texture, world_pos.xz / fog_size).r;
	float light = f < 0.5
		? mix(unexplored_brightness, explored_brightness, f * 2.0)
		: mix(explored_brightness, 1.0, (f - 0.5) * 2.0);
	ALBEDO = c * light;
	ROUGHNESS = 1.0;
}
