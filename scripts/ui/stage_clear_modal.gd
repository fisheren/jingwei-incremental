class_name StageClearModal
extends CanvasLayer

var _overlay: ColorRect
var _title_label: Label
var _body_label: Label


func _ready() -> void:
	layer = 20
	_build_ui()
	_overlay.visible = false
	EventBus.stage_completed.connect(_on_stage_completed)


func _build_ui() -> void:
	_overlay = ColorRect.new()
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.color = Color(0.10, 0.08, 0.06, 0.56)
	add_child(_overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(560.0, 300.0)
	panel.add_theme_stylebox_override("panel", ChineseTheme.make_scroll_panel_style())
	center.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 20)
	panel.add_child(vbox)

	_title_label = Label.new()
	_title_label.text = "沧海桑田 · 东海成陆！"
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.add_theme_font_size_override("font_size", 32)
	_title_label.add_theme_color_override("font_color", ChineseTheme.VERMILION)
	vbox.add_child(_title_label)

	_body_label = Label.new()
	_body_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body_label.add_theme_font_size_override("font_size", 18)
	_body_label.add_theme_color_override("font_color", ChineseTheme.INK_DARK)
	vbox.add_child(_body_label)

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 24)
	vbox.add_child(btn_row)

	var stay_btn := Button.new()
	stay_btn.text = "留此赏景"
	stay_btn.custom_minimum_size = Vector2(150.0, 48.0)
	ChineseTheme.apply_button_style(stay_btn, 18)
	stay_btn.pressed.connect(func() -> void: _overlay.visible = false)
	btn_row.add_child(stay_btn)

	var next_btn := Button.new()
	next_btn.text = "前往下一海域"
	next_btn.custom_minimum_size = Vector2(180.0, 48.0)
	ChineseTheme.apply_button_style(next_btn, 18)
	next_btn.pressed.connect(_on_next_stage_pressed)
	btn_row.add_child(next_btn)


func _on_stage_completed(stage_id: StringName) -> void:
	var stage := ContentRegistry.get_stage(stage_id)
	var stage_name := stage.display_name if stage != null else "当前海域"
	_body_label.text = "你已将「%s」全部填为绿洲！\n累计投石 %d 次，可保留全部鸟群与强化，前往更深邃的新海域继续填海。" % [
		stage_name,
		GameState.total_stones_dropped,
	]
	_overlay.visible = true


func _on_next_stage_pressed() -> void:
	_overlay.visible = false
	GameState.advance_to_next_stage()
	SaveSystem.save_game()
