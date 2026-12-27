class_name GlacierArena
extends SanctumArena
## The Aurora Glacier: the board of sea-green enamel and pale gold hovers over drifting ice, under northern lights and
## among snowy peaks. Snow falls past it.

const SKY := preload("res://shaders/aurora_sky.gdshader")
const ICE := preload("res://shaders/ice_sea.gdshader")
const PLATES := preload("res://art/aurora/ice.webp")
const HORIZON := preload("res://art/aurora/horizon.webp")
const ICE_DEPTH := -22.0
## Where the ground melts into the sky; in linear light, as tools/godot/horizon_art.py has it.
const FAR_HAZE := Vector3(0.01, 0.05, 0.075)
const SNOW_COLOR := Color(0.85, 0.95, 1.0, 0.8)
const FLAKES := 170


func _init() -> void:
	super()
	ambience = "ambience_glacier"
	dust = Color(0.42, 0.7, 0.8)
	marble = Color(0.1, 0.3, 0.38)
	sunlight = Color(0.86, 0.95, 1.0)
	shade_light = Color(0.2, 0.85, 0.8)
	haze = Color(0.16, 0.36, 0.42)
	lantern_color = Color(0.45, 1.0, 0.86)
	enamel = Color(0.2, 0.72, 0.82, 0.85)
	metal = Color(0.84, 0.95, 1.0, 0.8)
	stones = Color(0.1, 0.8, 0.7)
	skylight = Color(0.62, 0.9, 1.0, 0.8)


func _add_surroundings() -> void:
	_add_dome(SKY, HORIZON, FAR_HAZE)
	_add_plates(ICE, PLATES, ICE_DEPTH, FAR_HAZE)
	var flake := Effects.spark_mesh(0.045, SNOW_COLOR)
	var motion := _add_drift(flake, FLAKES, 11.0, Vector3(0, 4, -2), Vector3(13, 6, 11))
	motion.gravity = Vector3(0.02, -0.1, 0)
	motion.turbulence_enabled = true
	motion.turbulence_noise_strength = 0.4
