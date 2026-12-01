class_name Lighting
extends RefCounted
## Sun, sky and exposure per biome (P4-18), to the art direction's "sunlit,
## high-contrast battlefield" (docs/04-art-pipeline.md): temperate is a
## bright clear day; desert a hard, warm, high sun with a sandy haze at the
## horizon; winter a low cool sun with long shadows under a pale sky. Ambient
## light stays low enough that the muted palette doesn't wash out (checked on
## real renders since P1-30). View only.

const PRESETS: Dictionary = {
	"temperate": {"sun": Color(1.0, 0.96, 0.88), "energy": 1.0, "pitch": -52.0, "yaw": -35.0,
		"sky_top": Color(0.32, 0.52, 0.84), "horizon": Color(0.74, 0.81, 0.9), "ground": Color(0.3, 0.32, 0.26),
		"ambient": 0.45, "exposure": 0.92},
	"desert": {"sun": Color(1.0, 0.91, 0.76), "energy": 1.12, "pitch": -62.0, "yaw": -30.0,
		"sky_top": Color(0.42, 0.6, 0.86), "horizon": Color(0.93, 0.85, 0.7), "ground": Color(0.5, 0.42, 0.32),
		"ambient": 0.5, "exposure": 0.86},
	"winter": {"sun": Color(0.9, 0.94, 1.0), "energy": 0.92, "pitch": -36.0, "yaw": -40.0,
		"sky_top": Color(0.5, 0.62, 0.8), "horizon": Color(0.86, 0.89, 0.93), "ground": Color(0.6, 0.62, 0.66),
		"ambient": 0.55, "exposure": 0.84},
}


static func preset(biome: String) -> Dictionary:
	return PRESETS.get(biome, PRESETS["temperate"])


## Builds the world's environment and sun for `biome` under `parent`; returns the sun.
static func build(parent: Node, biome: String) -> DirectionalLight3D:
	var p: Dictionary = preset(biome)
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = p["sky_top"]
	sky_mat.sky_horizon_color = p["horizon"]
	sky_mat.ground_horizon_color = p["horizon"]
	sky_mat.ground_bottom_color = p["ground"]
	var sky := Sky.new()
	sky.sky_material = sky_mat
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = p["ambient"]
	env.ambient_light_sky_contribution = 0.6
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = p["exposure"]
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	parent.add_child(world_env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(p["pitch"], p["yaw"], 0.0)
	sun.light_color = p["sun"]
	sun.light_energy = p["energy"]
	sun.shadow_enabled = true
	sun.add_to_group("shadow_lights")   # GameSettings turns shadows on and off
	parent.add_child(sun)
	return sun
