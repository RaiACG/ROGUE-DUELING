class_name ForgeArena
extends SanctumArena
## The Dragon's Forge: the board of dark red enamel hovers over a sea of lava among volcanoes. Embers rise past it.

const SKY := preload("res://shaders/forge_sky.gdshader")
const LAVA := preload("res://shaders/lava_sea.gdshader")
const PLATES := preload("res://art/forge/lava.webp")
const HORIZON := preload("res://art/forge/horizon.webp")
const LAVA_DEPTH := -22.0
## Where the ground melts into the sky; in linear light, as tools/godot/horizon_art.py has it.
const FAR_HAZE := Vector3(0.085, 0.016, 0.012)
const LAND_TURNED := 0.33 # so that a volcano stands behind the board
const EMBER_COLOR := Color(1.0, 0.42, 0.12, 0.95)
const EMBERS := 130


func _init() -> void:
	super()
	ambience = "ambience_forge"
	dust = Color(0.62, 0.26, 0.16)
	marble = Color(0.36, 0.1, 0.1)
	sunlight = Color(1.0, 0.84, 0.7)
	shade_light = Color(1.0, 0.36, 0.2)
	haze = Color(0.4, 0.13, 0.09)
	lantern_color = Color(1.0, 0.56, 0.16)
	enamel = Color(0.92, 0.4, 0.34, 0.85)
	stones = Color(0.95, 0.2, 0.08)
	skylight = Color(1.0, 0.62, 0.46, 0.7)


func _add_surroundings() -> void:
	_add_dome(SKY, HORIZON, FAR_HAZE, LAND_TURNED)
	_add_plates(LAVA, PLATES, LAVA_DEPTH, FAR_HAZE)
	var spark := Effects.spark_mesh(0.045, EMBER_COLOR)
	var motion := _add_drift(spark, EMBERS, 9.0, Vector3(0, -2, -2), Vector3(13, 5, 11))
	motion.gravity = Vector3(0.05, 0.16, 0)
	motion.turbulence_enabled = true
	motion.turbulence_noise_strength = 0.5
