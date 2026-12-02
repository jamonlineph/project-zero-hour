// Rock and sandstone obstacles (map dressing, P4-19) under the fog of war:
// the terrain's rock layer projected from three sides (so faces and tops
// both read as stone), tinted with the biome's obstacle color, a little
// darker toward the foot. FogOfWar feeds the fog like fog_terrain.gdshader.
shader_type spatial;
render_mode specular_disabled;

uniform vec4 albedo : source_color = vec4(0.5, 0.5, 0.5, 1.0);   // the biome's obstacle color
uniform sampler2D fog_texture : filter_linear, repeat_disable;
uniform vec2 fog_size = vec2(128.0, 128.0);
uniform float explored_brightness = 0.45;
uniform float unexplored_brightness = 0.04;
uniform sampler2D rock_layer : source_color, filter_linear_mipmap, repeat_enable;
uniform float tile_m = 6.0;
uniform float ground_y = 0.0;   // where the darkening at the foot ends

varying vec3 world_pos;
varying vec3 world_normal;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 n = normalize(world_normal);
	vec3 w = pow(abs(n), vec3(4.0));
	w /= (w.x + w.y + w.z);
	vec3 r = texture(rock_layer, world_pos.zy / tile_m).rgb * w.x
		+ texture(rock_layer, world_pos.xz / tile_m).rgb * w.y
		+ texture(rock_layer, world_pos.xy / tile_m).rgb * w.z;
	vec3 c = r * albedo.rgb * 2.1;   // the layer averages about 0.47 grey
	c *= mix(0.75, 1.0, clamp((world_pos.y - ground_y) / 2.0, 0.0, 1.0));
	float f = texture(fog_texture, world_pos.xz / fog_size).r;
	float light = f < 0.5
		? mix(unexplored_brightness, explored_brightness, f * 2.0)
		: mix(explored_brightness, 1.0, (f - 0.5) * 2.0);
	ALBEDO = c * light;
	ROUGHNESS = 1.0;
}
