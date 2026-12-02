class_name Biomes
extends RefCounted
## Map looks by biome (P3-23): ground, water and building colors, and how
## obstacles are drawn. A map picks one with "biome" in map.json; the view
## reads it, the sim never does. All original placeholder palettes. Since
## P4-17 each biome also names its base ground layer (TerrainLayers) and tints
## the shared dirt, rock and road layers (reddish in the desert, cold in winter).

const TEMPERATE := {
	"grass": Color(0.36, 0.42, 0.28), "rock": Color(0.45, 0.43, 0.40), "earth": Color(0.33, 0.30, 0.22),
	"mud": Color(0.30, 0.27, 0.20), "water": Color(0.20, 0.32, 0.36),
	"obstacle": "rock", "obstacle_color": Color(0.45, 0.43, 0.40),
	"walls": [Color(0.78, 0.72, 0.60), Color(0.62, 0.40, 0.30), Color(0.84, 0.82, 0.76)],
	"roofs": [Color(0.45, 0.20, 0.16), Color(0.30, 0.30, 0.32)],
	"base_layer": "grass",
}
const DESERT := {
	"grass": Color(0.74, 0.64, 0.45), "rock": Color(0.62, 0.45, 0.32), "earth": Color(0.66, 0.55, 0.38),
	"mud": Color(0.55, 0.47, 0.33), "water": Color(0.18, 0.42, 0.44),
	"obstacle": "mesa", "obstacle_color": Color(0.64, 0.46, 0.33),
	"walls": [Color(0.93, 0.91, 0.86), Color(0.80, 0.56, 0.40), Color(0.88, 0.80, 0.66)],
	"roofs": [Color(0.72, 0.48, 0.34), Color(0.58, 0.54, 0.48)],
	"base_layer": "sand", "dirt_tint": Color(1.18, 0.98, 0.82), "rock_tint": Color(1.2, 0.92, 0.74),
	"road_tint": Color(1.12, 1.02, 0.9),
}
const WINTER := {
	"grass": Color(0.86, 0.88, 0.90), "rock": Color(0.50, 0.52, 0.55), "earth": Color(0.70, 0.72, 0.74),
	"mud": Color(0.55, 0.57, 0.60), "water": Color(0.62, 0.72, 0.80),
	"obstacle": "trees", "obstacle_color": Color(0.16, 0.28, 0.20),
	"walls": [Color(0.55, 0.38, 0.26), Color(0.70, 0.62, 0.52), Color(0.45, 0.30, 0.22)],
	"roofs": [Color(0.88, 0.90, 0.92), Color(0.80, 0.82, 0.86)],
	"base_layer": "snow", "dirt_tint": Color(1.0, 1.03, 1.1), "rock_tint": Color(0.92, 0.97, 1.05), "worn": 0.2,
	"road_tint": Color(0.95, 0.97, 1.02),
}
const ALL := {"temperate": TEMPERATE, "desert": DESERT, "winter": WINTER}


static func palette(biome: String) -> Dictionary:
	return ALL.get(biome, TEMPERATE)
