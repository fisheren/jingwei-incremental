class_name SkillBar
extends CanvasLayer

const SKILL_ORDER: Array[StringName] = [&"barrage", &"mountain", &"wind"]

var _buttons: Dictionary = {} # StringName -> Button


func _ready() -> void:
	layer = 14
	_build_ui()
	EventBus.skill_cooldowns_updated.connect(_refresh)
	EventBus.state_loaded.connect(_refresh)
	_refresh()


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_1:
			GameState.try_cast_skill(&"barrage")
		elif event.keycode == KEY_2:
			GameState.try_cast_skill(&"mountain")
		elif event.keycode == KEY_3:
			GameState.try_cast_skill(&"wind")


func _build_ui() -> void:
	var panel := PanelContainer.new()
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 1.0
	panel.anchor_bottom = 1.0
	panel.offset_left = -285.0
	panel.offset_right = 285.0
	panel.offset_top = -92.0
	panel.offset_bottom = -14.0
	panel.add_theme_stylebox_override("panel", ChineseTheme.make_topbar_style())
	add_child(panel)

	var hbox := HBoxContainer.new()
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.add_theme_constant_override("separation", 14)
	panel.add_child(hbox)

	for sid in SKILL_ORDER:
		var spec: Dictionary = GameState.SKILL_SPECS[sid]
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(168.0, 52.0)
		btn.tooltip_text = str(spec["desc"])
		btn.expand_icon = true
		var icon_path := str(spec["icon"])
		if ResourceLoader.exists(icon_path):
			btn.icon = load(icon_path)
		ChineseTheme.apply_button_style(btn, 15)
		var captured_id := sid
		btn.pressed.connect(func() -> void: GameState.try_cast_skill(captured_id))
		hbox.add_child(btn)
		_buttons[sid] = btn


func _refresh() -> void:
	for sid in SKILL_ORDER:
		if not _buttons.has(sid):
			continue
		var btn: Button = _buttons[sid]
		var spec: Dictionary = GameState.SKILL_SPECS[sid]
		var cd := float(GameState.skill_cooldowns.get(sid, 0.0))
		if cd > 0.05:
			btn.disabled = true
			btn.text = "[%s] %s (%.0fs)" % [spec["hotkey"], spec["name"], ceilf(cd)]
		else:
			btn.disabled = false
			btn.text = "[%s] %s" % [spec["hotkey"], spec["name"]]
