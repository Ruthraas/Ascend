extends VBoxContainer

signal exercise_requested(exercise: String, difficulty: String, duration: int)
signal history_requested
signal quick_requested(exercise: String)

const SEMIBOLD = preload("res://ui/ascend_semibold.tres")
const Plot = preload("res://ui/dashboard_plot.gd")
const Summary = preload("res://analytics/dashboard_summary.gd")
const Progress = preload("res://analytics/dashboard_progress.gd")
const History = preload("res://storage/session_history.gd")
const EXERCISES := {"basic": "CLASSIC_BASIC", "gridshot": "CLASSIC_GRIDSHOT", "microshot": "CLASSIC_MICROSHOT", "tracking": "CLASSIC_TRACKING"}

const DIFFICULTIES := {"easy": "CLASSIC_EASY", "normal": "CLASSIC_NORMAL", "hard": "CLASSIC_HARD"}

@onready var routine: VBoxContainer = $Routine
@onready var daily: Label = $Daily
@onready var lifetime: Label = $Lifetime
@onready var rationale: Label = $Rationale
@onready var recommendation: Button = $Recommendation
@onready var recent: VBoxContainer = $Recent
@onready var empty: Label = $Empty

var _sessions: Array[Dictionary] = []
var _suggested_exercise: String


var _ring: Plot
var _trend: Plot
var _bars: Plot
var _ratio: Label
var _welcome: RichTextLabel
var _routine_start: Button
var _metric_values: Array[Label] = []
var _changes: Array[Label] = []
var _days: Array[Label] = []
var _rows: Array[BoxContainer] = []
var _quick: GridContainer
var _metrics_row: GridContainer
var _routine_columns: BoxContainer
var _next_routine := "gridshot"


func _ready() -> void:
	_build_layout()
	recommendation.pressed.connect(func() -> void: exercise_requested.emit(_suggested_exercise, "normal", 30))


func refresh(directory: String) -> void:
	_sessions = History.new(directory.path_join("session_history")).load_sessions()
	refresh_language()


func refresh_language() -> void:
	var offset: int = Time.get_time_zone_from_system().bias
	var result := Progress.summarize(_sessions, Time.get_date_string_from_system(), offset)
	_update_visuals(result.today, offset)
	daily.text = tr(&"HOME_DAILY_PROGRESS") % result.today.size()
	lifetime.text = tr(&"HOME_TOTAL_COMPLETE") % result.completed
	for child: Node in routine.get_children():
		routine.remove_child(child)
		child.queue_free()
	for exercise: String in Progress.ROUTINE:
		var name_key: String = EXERCISES[exercise]
		var label_key := &"HOME_ROUTINE_DONE" if result.today.has(exercise) else &"HOME_TRAIN_EXERCISE"
		_add_shortcut(routine, tr(label_key) % tr(name_key), exercise, "normal", 30)
	var suggestion: Dictionary = result.recommendation
	_suggested_exercise = suggestion.exercise
	recommendation.visible = suggestion.reason in ["accuracy", "tracking"]
	if recommendation.visible:
		recommendation.text = tr(&"HOME_TRAIN_EXERCISE") % tr(EXERCISES[_suggested_exercise])
	match suggestion.reason:
		"accuracy":
			rationale.text = tr(&"HOME_LOW_ACCURACY") % [suggestion.percent, suggestion.count]
		"tracking":
			rationale.text = tr(&"HOME_LOW_TRACKING") % [suggestion.percent, suggestion.count]
		"insufficient":
			rationale.text = tr(&"HOME_ROUTINE_COMPLETE") if result.today.size() == 3 else tr(&"HOME_MORE_SAMPLES")
		_:
			rationale.text = tr(&"HOME_ROUTINE_COMPLETE") if result.today.size() == 3 else tr(&"HOME_NEXT_ROUTINE")
	for child: Node in recent.get_children():
		recent.remove_child(child)
		child.queue_free()
	empty.visible = result.recent.is_empty()
	for record: Dictionary in result.recent:
		var level := tr(DIFFICULTIES.get(record.difficulty, "CLASSIC_NORMAL"))
		var seconds := int(record.duration_seconds)
		var text := tr(&"HOME_REPEAT_EXERCISE") % [tr(EXERCISES[record.exercise]), level, seconds]
		_add_shortcut(recent, text, record.exercise, record.difficulty, seconds)


func _add_shortcut(parent: VBoxContainer, text: String, exercise: String, difficulty: String, seconds: int) -> void:
	var button := Button.new()
	button.custom_minimum_size.y = 44
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.text = text
	button.pressed.connect(exercise_requested.emit.bind(exercise, difficulty, seconds))
	parent.add_child(button)

func _build_layout() -> void:
	add_theme_constant_override("separation", 16)
	var history_button: Button = $History
	history_button.pressed.connect(func() -> void: history_requested.emit())
	var hero := PanelContainer.new()
	hero.custom_minimum_size.y = 180
	var background := StyleBoxFlat.new()
	background.bg_color = Color("#111318")
	hero.add_theme_stylebox_override("panel", background)
	hero.clip_contents = true
	add_child(hero)
	var art := TextureRect.new()
	art.texture = preload("res://assets/ascend/banner-portrait.webp")
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hero.add_child(art)
	var hero_text := VBoxContainer.new()
	hero_text.alignment = BoxContainer.ALIGNMENT_CENTER
	var inset := MarginContainer.new()
	inset.add_theme_constant_override("margin_left", 24)
	inset.add_theme_constant_override("margin_right", 18)
	inset.add_theme_constant_override("margin_top", 8)
	inset.add_theme_constant_override("margin_bottom", 8)
	inset.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hero.add_child(inset)
	inset.add_child(hero_text)
	_welcome = RichTextLabel.new()
	_welcome.bbcode_enabled = true
	_welcome.fit_content = true
	_welcome.scroll_active = false
	_welcome.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_welcome.add_theme_font_override("bold_font", SEMIBOLD)
	_welcome.add_theme_font_size_override("normal_font_size", 34)
	_welcome.add_theme_font_size_override("bold_font_size", 34)
	hero_text.add_child(_welcome)
	_label(hero_text, "UI_WELCOME_SUB", 16, true)

	var first := _row()
	var daily_card := _card(first)
	_section(daily_card, "calendar", "UI_DAILY")
	_routine_columns = BoxContainer.new()
	_routine_columns.add_theme_constant_override("separation", 12)
	daily_card.add_child(_routine_columns)
	var daily_copy := VBoxContainer.new()
	daily_copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_routine_columns.add_child(daily_copy)
	_label(daily_copy, "UI_ROUTINE_NAME", 21)
	_label(daily_copy, "UI_ROUTINE_TIME", 13, true)
	_routine_start = _play_button("UI_START_ROUTINE")
	_routine_start.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	daily_copy.add_child(_routine_start)
	_routine_start.pressed.connect(func() -> void: quick_requested.emit(_next_routine))
	_ring = _plot(_routine_columns, Plot.Kind.RING, 112)
	_ring.custom_minimum_size.x = 128
	_ring.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_ratio = Label.new()
	_ratio.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ratio.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ratio.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_ratio.add_theme_font_size_override("font_size", 22)
	_ratio.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ring.add_child(_ratio)
	daily.hide()

	var performance := _card(first)
	var performance_header := _section(performance, "performance", "UI_7DAY_PERFORMANCE")
	history_button.reparent(performance_header)
	history_button.text = "UI_HISTORY"
	_metrics_row = GridContainer.new()
	_metrics_row.columns = 3
	_metrics_row.add_theme_constant_override("h_separation", 10)
	performance.add_child(_metrics_row)
	for key: String in ["HISTORY_METRIC_ACCURACY", "HISTORY_METRIC_REACTION", "HISTORY_METRIC_CONSISTENCY"]:
		var metric := VBoxContainer.new()
		metric.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_metrics_row.add_child(metric)
		_label(metric, key, 12, true)
		_metric_values.append(_label(metric, "", 26))
		_changes.append(_label(metric, "", 12, true))
	_trend = _plot(performance, Plot.Kind.LINE, 44)

	var second := _row()
	var weekly := _card(second, 0.75)
	_section(weekly, "performance", "UI_WEEK")
	_bars = _plot(weekly, Plot.Kind.BARS, 76)
	var weekdays := HBoxContainer.new()
	weekdays.add_theme_constant_override("separation", 0)
	weekly.add_child(weekdays)
	for index: int in 7:
		var day := _label(weekdays, "", 12, true)
		day.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		day.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_days.append(day)
	var rank := _card(second, 1.25)
	_section(rank, "competitive_academy", "UI_EVOLUTION")
	var steps := HFlowContainer.new()
	steps.add_theme_constant_override("h_separation", 7)
	rank.add_child(steps)
	for key: String in ["IRON", "BRONZE", "SILVER", "GOLD", "PLATINUM", "DIAMOND", "ASCENDANT", "IMMORTAL", "RADIANT"]:
		var badge := VBoxContainer.new()
		badge.custom_minimum_size.x = 70.0
		badge.add_theme_constant_override("separation", 4)
		steps.add_child(badge)
		var emblem := TextureRect.new()
		emblem.texture = preload("res://assets/ascend/rank.svg")
		emblem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		emblem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		emblem.custom_minimum_size.y = 36
		badge.add_child(emblem)
		var step := _label(badge, "UI_RANK_" + key, 12, true)
		step.autowrap_mode = TextServer.AUTOWRAP_OFF
		step.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label(rank, "UI_NO_RANK", 13, true)

	var quick := _card(self)
	_section(quick, "classic_aim", "UI_QUICK")
	_quick = GridContainer.new()
	_quick.add_theme_constant_override("h_separation", 12)
	_quick.add_theme_constant_override("v_separation", 12)
	quick.add_child(_quick)
	for entry: Array in [["gridshot", "classic_aim"], ["microshot", "microshot"], ["tracking", "tracking"], ["random", "random"]]:
		var tile := _card(_quick)
		var tile_row := HBoxContainer.new()
		tile_row.add_theme_constant_override("separation", 10)
		tile.add_child(tile_row)
		var copy := VBoxContainer.new()
		copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		copy.add_theme_constant_override("separation", 4)
		tile_row.add_child(copy)
		var title: String = EXERCISES.get(entry[0], "UI_RANDOM")
		_section(copy, entry[1], title)
		_label(copy, "UI_QUICK_" + str(entry[0]).to_upper(), 13, true)
		var launch := _play_button()
		launch.custom_minimum_size.x = 44
		launch.size_flags_vertical = Control.SIZE_SHRINK_END
		launch.tooltip_text = title
		launch.accessibility_name = title
		tile_row.add_child(launch)
		launch.pressed.connect(_launch_quick.bind(entry[0]))

	var history := _card(self)
	_section(history, "performance", "HOME_RECENT")
	for node: Control in [empty, recent, rationale, recommendation, lifetime, routine, $ClassicShortcut]:
		node.reparent(history)
	$RecentTitle.hide()


func _update_visuals(done: Dictionary, bias: int) -> void:
	_welcome.text = "[b]" + (tr(&"UI_WELCOME") % "[color=#FF3658]Ascend[/color]") + "[/b]"
	_ring.update_plot([done.size() / 3.0])
	_ratio.text = "%d/3" % done.size()
	_routine_start.disabled = done.size() == 3
	for exercise: String in Progress.ROUTINE:
		if not done.has(exercise):
			_next_routine = exercise
			break
	var now := int(Time.get_unix_time_from_system()) + bias * 60
	var stats := Summary.summarize(_sessions, now, bias * 60)
	var captions := PackedStringArray()
	var accuracy_captions := PackedStringArray()
	for index: int in 7:
		var date := Time.get_datetime_dict_from_unix_time(now - (6 - index) * 86400)
		var day := tr(["UI_SUN", "UI_MON", "UI_TUE", "UI_WED", "UI_THU", "UI_FRI", "UI_SAT"][date.weekday])
		_days[index].text = day
		captions.append("%s · %.1f min" % [day, stats.bars[index]])
		accuracy_captions.append(day + " · " + ("%.1f%%" % stats.points[index] if stats.points[index] != null else "—"))
	_bars.update_plot(stats.bars, captions)
	_trend.update_plot(stats.points, accuracy_captions)
	for index: int in 3:
		var value: Variant = stats.current[index]
		var previous: Variant = stats.previous[index]
		_metric_values[index].text = "—" if value == null else (("%.1f%%" if index == 0 else "%.0f ms") % value)
		_changes[index].text = tr(&"UI_NO_DATA") if value == null else ""
		if value != null and previous != null:
			var delta := float(value) - float(previous)
			_changes[index].text = ("%+.1f pp" if index == 0 else "%+.0f ms") % delta
			var favorable := delta > 0.0 if index == 0 else delta < 0.0
			_changes[index].modulate = Color("#35d875") if favorable else Color.WHITE
		_changes[index].tooltip_text = tr(&"UI_PREVIOUS_PERIOD")


func _launch_quick(exercise: String) -> void:
	quick_requested.emit(exercise if exercise != "random" else Progress.ROUTINE.pick_random())


func reflow(available_width: float) -> void:
	if _quick == null:
		return
	for row: BoxContainer in _rows:
		row.vertical = available_width < 720
	_quick.columns = 4 if available_width >= 900 else (2 if available_width >= 460 else 1)
	_metrics_row.columns = 3 if available_width >= 460 else 1
	_routine_columns.vertical = available_width < 420



func _row() -> BoxContainer:
	var row := BoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	add_child(row)
	_rows.append(row)
	return row


func _card(parent: Control, ratio: float = 1.0) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.theme_type_variation = &"CardPanel"
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_stretch_ratio = ratio
	parent.add_child(panel)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 8)
	panel.add_child(content)
	return content


func _section(parent: Control, icon: String, title: String) -> HBoxContainer:
	var header := HBoxContainer.new()
	parent.add_child(header)
	var art := TextureRect.new()
	art.texture = load("res://assets/ascend/%s.svg" % icon)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.custom_minimum_size = Vector2(20, 20)
	art.modulate = Color("#ff526d")
	header.add_child(art)
	var title_label := _label(header, title, 17)
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return header


func _label(parent: Control, title: String, font_size: int, muted: bool = false) -> Label:
	var label := Label.new()
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.text = title
	if muted:
		label.theme_type_variation = &"MutedLabel"
	if font_size >= 17:
		label.add_theme_font_override("font", SEMIBOLD)
	label.add_theme_font_size_override("font_size", font_size)
	parent.add_child(label)
	return label


func _plot(parent: Control, kind: Plot.Kind, minimum_height: float) -> Plot:
	var plot := Plot.new()
	plot.kind = kind
	plot.custom_minimum_size.y = minimum_height
	plot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(plot)
	return plot


func _play_button(title: String = "") -> Button:
	var button := Button.new()
	button.text = title
	button.icon = preload("res://assets/ascend/play.svg")
	button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER if title.is_empty() else HORIZONTAL_ALIGNMENT_LEFT
	button.custom_minimum_size.y = 44
	button.theme_type_variation = &"DashboardPlay"
	return button
