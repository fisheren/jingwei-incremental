class_name MainHUD
extends CanvasLayer

signal toggle_shop_requested()
signal focus_frontier_requested()
signal open_tech_tree_requested()

const TEX_WILLPOWER := preload("res://assets/sprites/ui/icon_willpower.png")
const TEX_ESSENCE := preload("res://assets/sprites/ui/icon_sea_essence.png")

var _stage_label: Label
var _progress_bar: ProgressBar
var _progress_pct_label: Label
var _rates_label: Label
var _willpower_label: Label
var _essence_label: Label
var _frenzy_pill: PanelContainer
var _frenzy_label: Label
var _save_btn: Button
var _reset_btn: Button
var _shop_toggle_btn: Button

var _banner_panel: PanelContainer
var _banner_title: Label
var _banner_sub: Label
var _banner_tween: Tween

var _reset_confirm_pending: bool = false
var _rate_refresh_timer: float = 0.0


func _ready() -> void:
	layer = 10
	_build_ui()
	_connect_events()
	_refresh_all()


func _process(delta: float) -> void:
	_rate_refresh_timer += delta
	if _rate_refresh_timer >= 0.4:
		_rate_refresh_timer = 0.0
		_refresh_rates()


func _build_ui() -> void:
	var top_bar := PanelContainer.new()
	top_bar.anchor_left = 0.0
	top_bar.anchor_right = 1.0
	top_bar.offset_left = 18.0
	top_bar.offset_top = 12.0
	top_bar.offset_right = -18.0
	top_bar.offset_bottom = 82.0
	top_bar.add_theme_stylebox_override("panel", ChineseTheme.make_topbar_style())
	add_child(top_bar)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 18)
	top_bar.add_child(hbox)

	# Stage & progress
	_stage_label = Label.new()
	_stage_label.add_theme_font_size_override("font_size", 24)
	_stage_label.add_theme_color_override("font_color", ChineseTheme.VERMILION)
	hbox.add_child(_stage_label)

	_progress_bar = ProgressBar.new()
	_progress_bar.custom_minimum_size = Vector2(260.0, 24.0)
	_progress_bar.max_value = 100.0
	_progress_bar.show_percentage = false
	_progress_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ChineseTheme.apply_progress_bar_style(_progress_bar)
	hbox.add_child(_progress_bar)

	_progress_pct_label = Label.new()
	_progress_pct_label.custom_minimum_size = Vector2(68.0, 0.0)
	_progress_pct_label.add_theme_font_size_override("font_size", 19)
	_progress_pct_label.add_theme_color_override("font_color", ChineseTheme.INK_DARK)
	hbox.add_child(_progress_pct_label)

	_rates_label = Label.new()
	_rates_label.add_theme_font_size_override("font_size", 15)
	_rates_label.add_theme_color_override("font_color", ChineseTheme.INK_MUTED)
	hbox.add_child(_rates_label)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox.add_child(spacer)

	# Frenzy pill
	_frenzy_pill = PanelContainer.new()
	_frenzy_pill.visible = false
	var f_style := StyleBoxFlat.new()
	f_style.bg_color = Color(0.84, 0.34, 0.22, 0.94)
	f_style.border_color = Color(0.98, 0.84, 0.44, 1.0)
	f_style.set_border_width_all(2)
	f_style.set_corner_radius_all(12)
	f_style.set_content_margin_all(6)
	_frenzy_pill.add_theme_stylebox_override("panel", f_style)
	hbox.add_child(_frenzy_pill)

	_frenzy_label = Label.new()
	_frenzy_label.add_theme_font_size_override("font_size", 15)
	_frenzy_label.add_theme_color_override("font_color", ChineseTheme.CREAM_LIGHT)
	_frenzy_pill.add_child(_frenzy_label)

	# Willpower counter
	var wp_box := HBoxContainer.new()
	wp_box.add_theme_constant_override("separation", 8)
	hbox.add_child(wp_box)

	var wp_icon := TextureRect.new()
	wp_icon.texture = TEX_WILLPOWER
	wp_icon.custom_minimum_size = Vector2(40.0, 40.0)
	wp_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	wp_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	wp_box.add_child(wp_icon)

	_willpower_label = Label.new()
	_willpower_label.custom_minimum_size = Vector2(148.0, 0.0)
	_willpower_label.add_theme_font_size_override("font_size", 22)
	_willpower_label.add_theme_color_override("font_color", ChineseTheme.GOLD_DEEP)
	wp_box.add_child(_willpower_label)

	# Sea Essence counter
	var ess_box := HBoxContainer.new()
	ess_box.add_theme_constant_override("separation", 6)
	hbox.add_child(ess_box)

	var ess_icon := TextureRect.new()
	ess_icon.texture = TEX_ESSENCE
	ess_icon.custom_minimum_size = Vector2(34.0, 34.0)
	ess_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ess_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ess_box.add_child(ess_icon)

	_essence_label = Label.new()
	_essence_label.custom_minimum_size = Vector2(88.0, 0.0)
	_essence_label.add_theme_font_size_override("font_size", 20)
	_essence_label.add_theme_color_override("font_color", Color(0.14, 0.46, 0.56, 1.0))
	ess_box.add_child(_essence_label)

	# Action buttons
	var tech_btn := Button.new()
	tech_btn.text = "山海神通"
	tech_btn.custom_minimum_size = Vector2(102.0, 40.0)
	ChineseTheme.apply_button_style(tech_btn, 15)
	tech_btn.pressed.connect(func() -> void: open_tech_tree_requested.emit())
	hbox.add_child(tech_btn)

	var focus_btn := Button.new()
	focus_btn.text = "定位前沿"
	focus_btn.custom_minimum_size = Vector2(102.0, 40.0)
	ChineseTheme.apply_button_style(focus_btn, 15)
	focus_btn.pressed.connect(func() -> void: focus_frontier_requested.emit())
	hbox.add_child(focus_btn)

	_save_btn = Button.new()
	_save_btn.text = "保存"
	_save_btn.custom_minimum_size = Vector2(78.0, 40.0)
	ChineseTheme.apply_button_style(_save_btn, 16)
	_save_btn.pressed.connect(_on_save_pressed)
	hbox.add_child(_save_btn)

	_reset_btn = Button.new()
	_reset_btn.text = "重置"
	_reset_btn.custom_minimum_size = Vector2(84.0, 40.0)
	ChineseTheme.apply_button_style(_reset_btn, 16)
	_reset_btn.pressed.connect(_on_reset_pressed)
	hbox.add_child(_reset_btn)

	_shop_toggle_btn = Button.new()
	_shop_toggle_btn.text = "收起卷轴"
	_shop_toggle_btn.custom_minimum_size = Vector2(114.0, 40.0)
	ChineseTheme.apply_button_style(_shop_toggle_btn, 16)
	_shop_toggle_btn.pressed.connect(func() -> void: toggle_shop_requested.emit())
	hbox.add_child(_shop_toggle_btn)

	# Gentle hint ribbon tucked right below top-left bar (never overlaps mountain!)
	var hint_pill := PanelContainer.new()
	hint_pill.offset_left = 22.0
	hint_pill.offset_top = 92.0
	hint_pill.offset_right = 560.0
	hint_pill.offset_bottom = 128.0
	hint_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var hp_style := StyleBoxFlat.new()
	hp_style.bg_color = Color(0.97, 0.94, 0.87, 0.78)
	hp_style.border_color = Color(0.68, 0.54, 0.36, 0.60)
	hp_style.set_border_width_all(1)
	hp_style.set_corner_radius_all(8)
	hp_style.set_content_margin_all(6)
	hint_pill.add_theme_stylebox_override("panel", hp_style)
	add_child(hint_pill)

	var hint := Label.new()
	hint.text = "左键点击海面：降下心念石 ｜ 滚轮 / 右键拖动 / A·D：浏览 24 段宽广东海"
	hint.add_theme_font_size_override("font_size", 14)
	hint.add_theme_color_override("font_color", ChineseTheme.INK_DARK)
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint_pill.add_child(hint)

	# Announcement banner (top-center)
	_banner_panel = PanelContainer.new()
	_banner_panel.anchor_left = 0.5
	_banner_panel.anchor_right = 0.5
	_banner_panel.offset_left = -240.0
	_banner_panel.offset_right = 240.0
	_banner_panel.offset_top = 94.0
	_banner_panel.offset_bottom = 166.0
	_banner_panel.visible = false
	_banner_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner_panel.add_theme_stylebox_override("panel", ChineseTheme.make_topbar_style())
	add_child(_banner_panel)

	var b_box := VBoxContainer.new()
	b_box.alignment = BoxContainer.ALIGNMENT_CENTER
	b_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner_panel.add_child(b_box)

	_banner_title = Label.new()
	_banner_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_title.add_theme_font_size_override("font_size", 20)
	_banner_title.add_theme_color_override("font_color", ChineseTheme.VERMILION)
	b_box.add_child(_banner_title)

	_banner_sub = Label.new()
	_banner_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_sub.add_theme_font_size_override("font_size", 14)
	_banner_sub.add_theme_color_override("font_color", ChineseTheme.INK_DARK)
	b_box.add_child(_banner_sub)


func _connect_events() -> void:
	EventBus.willpower_changed.connect(_on_willpower_changed)
	EventBus.sea_essence_changed.connect(_on_sea_essence_changed)
	EventBus.segment_updated.connect(func(_i: int, _c: float, _m: float, _p: int) -> void: _refresh_progress())
	EventBus.stage_changed.connect(func(_id: StringName) -> void: _refresh_all())
	EventBus.frenzy_changed.connect(_on_frenzy_changed)
	EventBus.banner_announced.connect(_show_banner)
	EventBus.state_loaded.connect(_refresh_all)


func set_shop_open_state(is_open: bool) -> void:
	if _shop_toggle_btn != null:
		_shop_toggle_btn.text = "收起卷轴" if is_open else "展开卷轴"


func _refresh_all() -> void:
	var stage := GameState.get_current_stage()
	_stage_label.text = stage.display_name if stage != null else "东海"
	_on_willpower_changed(GameState.willpower)
	_on_sea_essence_changed(GameState.sea_essence)
	_refresh_progress()
	_refresh_rates()
	_on_frenzy_changed(GameState.frenzy_time_left)


func _refresh_progress() -> void:
	var pct: float = GameState.get_total_progress_ratio() * 100.0
	_progress_bar.value = pct
	_progress_pct_label.text = "%.1f%%" % pct


func _refresh_rates() -> void:
	var fill_rate := GameState.get_recent_fill_per_sec()
	var wp_rate := GameState.get_recent_willpower_per_sec()
	var crit_pct := int(roundf(GameState.get_crit_chance() * 100.0))
	_rates_label.text = "填海 %s/秒 ｜ 愿力 %s/秒 ｜ 暴击 %d%%" % [
		NumberFormatter.format_number(fill_rate),
		NumberFormatter.format_number(wp_rate),
		crit_pct,
	]


func _on_willpower_changed(amount: float) -> void:
	_willpower_label.text = "愿力: %s" % NumberFormatter.format_number(amount)


func _on_sea_essence_changed(amount: int) -> void:
	if _essence_label != null:
		_essence_label.text = "晶: %d" % amount


func _on_frenzy_changed(time_left: float) -> void:
	_frenzy_pill.visible = time_left > 0.05
	if _frenzy_pill.visible:
		_frenzy_label.text = "顺风狂热 ×2 (%.1fs)" % time_left


func _show_banner(title: String, subtitle: String) -> void:
	if _banner_tween != null and _banner_tween.is_valid():
		_banner_tween.kill()
	_banner_title.text = title
	_banner_sub.text = subtitle
	_banner_panel.visible = true
	_banner_panel.modulate.a = 0.0
	_banner_panel.offset_top = 82.0
	_banner_panel.offset_bottom = 154.0

	_banner_tween = create_tween()
	_banner_tween.set_parallel(true)
	_banner_tween.tween_property(_banner_panel, "modulate:a", 1.0, 0.25)
	_banner_tween.tween_property(_banner_panel, "offset_top", 96.0, 0.25).set_ease(Tween.EASE_OUT)
	_banner_tween.tween_property(_banner_panel, "offset_bottom", 168.0, 0.25).set_ease(Tween.EASE_OUT)
	_banner_tween.chain().tween_interval(2.8)
	_banner_tween.tween_property(_banner_panel, "modulate:a", 0.0, 0.4)
	_banner_tween.tween_callback(func() -> void: _banner_panel.visible = false)


func _on_save_pressed() -> void:
	SaveSystem.save_game()
	_save_btn.text = "已保存"
	get_tree().create_timer(1.2).timeout.connect(func() -> void:
		if is_instance_valid(_save_btn):
			_save_btn.text = "保存"
	)


func _on_reset_pressed() -> void:
	if not _reset_confirm_pending:
		_reset_confirm_pending = true
		_reset_btn.text = "确认?"
		get_tree().create_timer(3.0).timeout.connect(func() -> void:
			_reset_confirm_pending = false
			if is_instance_valid(_reset_btn):
				_reset_btn.text = "重置"
		)
		return
	_reset_confirm_pending = false
	_reset_btn.text = "重置"
	SaveSystem.delete_save()
