class_name Hover
## A computer's mouse over a card or another item: it rises a little and brightens. A finger has nothing like it.

const RISE := 1.07
const LIGHT := Color(1.16, 1.16, 1.16)
const TIME := 0.12


## Lets `shown` rise while the mouse is over `control`, which may be the same node.
static func lift(control: Control, shown: Control) -> void:
	if not Desktop.is_on():
		return
	control.mouse_entered.connect(_raise.bind(shown, RISE, shown.modulate * LIGHT))
	control.mouse_exited.connect(_raise.bind(shown, 1.0, shown.modulate))


static func _raise(shown: Control, share: float, light: Color) -> void:
	shown.pivot_offset = shown.size / 2
	shown.z_index = int(share > 1.0) # over its neighbours
	var tween := shown.create_tween().set_parallel().set_ease(Tween.EASE_OUT)
	tween.tween_property(shown, "scale", Vector2.ONE * share, TIME)
	tween.tween_property(shown, "modulate", light, TIME)
