shader_type spatial;
// Tank tracks that run (P4-20b): plates every LINK meters along the track,
// moved by how far the vehicle has driven. Above the track's middle the links
// run forward, below it they run back, as a real track does against the hull.
// VehicleMotion sets `travel` every frame; one material per vehicle.

uniform vec4 tint : source_color = vec4(0.2, 0.19, 0.18, 1.0);
uniform float travel = 0.0;   // meters driven (model +Z is forward)
uniform float mid_y = 0.0;    // the track's middle height, in its own space
uniform float link_m = 0.32;

varying vec3 local_pos;

void vertex() {
	local_pos = VERTEX;
}

void fragment() {
	float dir = local_pos.y > mid_y ? 1.0 : -1.0;
	float f = fract((local_pos.z - travel * dir) / link_m);
	float plate = smoothstep(0.02, 0.1, f) * (1.0 - smoothstep(0.62, 0.7, f));
	ALBEDO = tint.rgb * COLOR.rgb * mix(0.45, 1.3, plate);
	ROUGHNESS = 0.85;
	METALLIC = 0.25;
}
