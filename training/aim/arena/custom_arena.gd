extends "res://training/aim/arena/arena_preview.gd"

const CustomConfig = preload("res://training/custom/custom_exercise.gd")
const SPACING: float = 2.0
const SWEEP_WIDTH: float = 3.0

class Slot:
	var anchor: Vector3
	var target: Target
	var appeared_usec: int = 0
	var next_usec: int = 0

var custom_config: CustomConfig
var _slots: Array[Slot] = []


func _enter_tree() -> void:
	$TargetPool.capacity = custom_config.count
	$TargetPool.target_radius = custom_config.radius


func _ready() -> void:
	duration_seconds = custom_config.duration
	player.set_physics_process(false)
	for index: int in custom_config.count:
		@warning_ignore("integer_division")
		var row := index / 3
		var columns := mini(3, custom_config.count - row * 3)
		var horizontal := (float(index % 3) - (columns - 1) * 0.5) * SPACING
		var height := 1.65 if custom_config.count <= 3 else 0.9 + row * 1.85
		var slot := Slot.new()
		slot.anchor = Vector3(horizontal, height, player.global_position.z - custom_config.distance)
		_slots.append(slot)
	super._ready()
	mouse_help.text = "TRIAL_AIM_HELP"
	score_label.show()


func _clear_targets() -> void:
	super._clear_targets()
	for slot: Slot in _slots:
		slot.target = null
		slot.next_usec = 0


func _physics_process(_delta: float) -> void:
	session.update()
	if session.state != SessionClock.State.RUNNING:
		return
	_update_clock_label()
	var now := session.elapsed_usec()
	var offset := 0.0
	if custom_config.movement == 1:
		offset = pingpong(now * custom_config.speed / USEC_PER_SECOND + SWEEP_WIDTH * 0.5, SWEEP_WIDTH) - SWEEP_WIDTH * 0.5
	# Clear all stale assignments before a spawn can reuse an inactive node.
	for slot: Slot in _slots:
		if slot.target != null and not slot.target.is_active():
			slot.target = null
			slot.next_usec = now + roundi(custom_config.respawn * USEC_PER_SECOND)
	for slot: Slot in _slots:
		var position := slot.anchor + Vector3(offset, 0, 0)
		if slot.target != null:
			slot.target.position = position
		elif now >= slot.next_usec:
			slot.target = target_pool.spawn(position, custom_config.target_lifetime())
			if slot.target != null:
				slot.appeared_usec = now


func _capture_shot_metrics(request: ShotEmitter.ShotRequest) -> void:
	var closest: Slot
	var best := -INF
	var forward := -request.pose.basis.z.normalized()
	for slot: Slot in _slots:
		if slot.target == null or not slot.target.is_active():
			continue
		var alignment := forward.dot(request.pose.origin.direction_to(slot.target.global_position))
		if alignment > best:
			best = alignment
			closest = slot
	var now := session.elapsed_usec()
	if closest == null:
		aim_metrics.capture(request, now, null, -1)
	else:
		aim_metrics.capture(request, now, closest.target, closest.appeared_usec)


func _refresh_metrics() -> void:
	super._refresh_metrics()
	var summary := aim_metrics.summary()
	score_label.text = tr(&"CLASSIC_SCORE") % custom_config.score(summary.hits, summary.misses)


func _refresh_controls() -> void:
	super._refresh_controls()
	var finished := session.state == SessionClock.State.FINISHED
	menu_button.visible = session.state != SessionClock.State.RUNNING
	clock_label.visible = not finished
	finish_button.visible = not finished
	pause_button.visible = not finished
	if finished:
		state_label.text = "CLASSIC_RESULTS"
		var summary := aim_metrics.summary()
		accuracy_readout.text = tr(&"CLASSIC_ACCURACY") % summary.accuracy_percent if summary.shots > 0 else tr(&"CLASSIC_NO_SHOTS")
		accuracy_readout.show()


func _return_to_menu() -> void:
	var menu := (load("res://app/main.tscn") as PackedScene).instantiate()
	menu.initial_route = &"custom_aim"
	menu.initial_custom_exercise = custom_config
	menu.get_node("%SettingsPanel").settings_directory = settings_directory
	if get_tree().change_scene_to_node(menu) != OK:
		menu.free()
		push_error("Could not return to Custom Aim.")
