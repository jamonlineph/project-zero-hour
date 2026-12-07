class_name VoiceCues
extends RefCounted
## Who says what in a match (P4-15), kept out of main.gd: the local player's
## units answer orders in their faction's voice, the announcer reports
## attacks and the end of the match, and its lines show as subtitles when
## the setting is on. The other announcements come from sim events in
## GameSounds.play_alert. Since P4-14 it also starts the biome's ambience and
## gives building placement its sounds.


static var _low_power: bool = false   ## the local player's grid was short last frame


static func wire(sounds: GameSounds, selection: SelectionController, hud: Hud, faction: String) -> void:
	_low_power = false
	sounds.voice.faction = faction
	selection.ordered.connect(func(command_type: int) -> void: sounds.voice.reply(reply_kind(command_type)))
	sounds.voice.announced.connect(func(text: String) -> void:
		if text != "" and GameSettings.current().subtitles:
			hud.show_notice(Loc.t(text), 3.0))


## The ambience loop, and placement: a swish when the ghost appears, a buzz
## when the spot is refused.
static func wire_sounds(sounds: GameSounds, placement: PlacementController, biome: String) -> void:
	sounds.start_ambience(biome)
	placement.placement_changed.connect(func(active: bool) -> void:
		if active:
			sounds.play_ui("ui_open"))
	placement.rejected.connect(func() -> void: sounds.play_ui("ui_error"))


## "attack" for orders that fight, "move" for the rest.
static func reply_kind(command_type: int) -> String:
	match command_type:
		SimCommand.Type.ATTACK, SimCommand.Type.ATTACK_MOVE, SimCommand.Type.ATTACK_GROUND, SimCommand.Type.USE_ABILITY:
			return "attack"
	return "move"


## Radar alert (we're being hit): the alarm, and the announcer naming the base
## or our forces.
static func under_attack(sounds: GameSounds, radar: RadarAlerts) -> void:
	sounds.play_ui("under_attack")   # its own gap keeps it from repeating
	var building: bool = not radar.alerts.is_empty() and bool(radar.alerts.back()["building"])
	sounds.voice.announce("base_attack" if building else "units_attack")


## Once per frame: the announcer says so when the grid goes short.
static func check_power(sounds: GameSounds, player: SimPlayer) -> void:
	var low: bool = player.low_power()
	if low and not _low_power:
		sounds.voice.announce("low_power")
	_low_power = low


static func game_over(sounds: GameSounds, won: bool, draw: bool) -> void:
	if not draw:
		sounds.voice.announce("victory" if won else "defeat")
