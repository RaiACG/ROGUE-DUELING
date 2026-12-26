class_name Lavish
## What the picture "Max" adds to the finest drawing of everything else: air that blows light up, light that bounces from
## one surface to the next, softer shadows and more sparks. For the strongest phones only. Whatever costs time in every
## frame of an animation without being seen there does not belong here: shadows of flashes, a blurred distance.

## Sparks and stones are this many times as many, and so much smaller.
const PARTICLES := 2.0
const PARTICLE_SIZE := 0.85
## The haze over the table: thin enough to keep every card clear while nothing shines in it.
const AIR_DENSITY := 0.006
const AIR_LENGTH := 46.0
const AIR_COLOR := Color(0.75, 0.7, 1.0)
const BOUNCE := 0.7
const BOUNCE_REACH := 3.0
const BOUNCE_FADE := Vector2(30.0, 60.0) # it is not looked for farther away than this

## Whether it is on; Effects and Impacts ask as they build something.
static var on := false


static func count(amount: int) -> int:
	return int(amount * PARTICLES) if on else amount


static func size(usual: float) -> float:
	return usual * PARTICLE_SIZE if on else usual


## The colour of lights that fly close together: so many more add up to white unless each is as much dimmer.
static func share(color: Color) -> Color:
	return Color(color, color.a / (PARTICLES * PARTICLE_SIZE * PARTICLE_SIZE)) if on else color


## Turns it on or off for a view and the arena it looks at.
static func apply(shown: bool, view: Viewport, environment: Environment) -> void:
	on = shown
	view.anisotropic_filtering_level = Viewport.ANISOTROPY_16X if on else Viewport.ANISOTROPY_4X
	RenderingServer.directional_soft_shadow_filter_set_quality(
			RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM if on else RenderingServer.SHADOW_QUALITY_SOFT_LOW)
	RenderingServer.environment_glow_set_use_bicubic_upscale(on)
	# Soft light needs no fine drawing: half the points in each direction look the same and cost a quarter.
	RenderingServer.environment_set_ssil_quality(
			RenderingServer.ENV_SSIL_QUALITY_LOW, true, 0.5, 4, BOUNCE_FADE.x, BOUNCE_FADE.y)
	environment.ssil_enabled = on
	environment.ssil_intensity = BOUNCE
	environment.ssil_radius = BOUNCE_REACH
	environment.volumetric_fog_enabled = on
	environment.volumetric_fog_density = AIR_DENSITY
	environment.volumetric_fog_albedo = AIR_COLOR
	environment.volumetric_fog_length = AIR_LENGTH
	environment.volumetric_fog_sky_affect = 0.0
	environment.volumetric_fog_ambient_inject = 0.0
