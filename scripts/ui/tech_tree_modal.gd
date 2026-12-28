class_name TechTreeModal
extends CanvasLayer

const TEX_ESSENCE := preload("res://assets/sprites/ui/icon_sea_essence.png")

var _overlay: ColorRect
var _essence_label: Label
var _prestige_label: Label
var _prestige_btn: Button
var _nodes_container: VBoxContainer


func _ready() -> void:
	layer = 18
	_build_ui()
	_overlay.visible = false
	EventBus.sea_essence_changed.connect(func(_a: int) -> void: _refresh())
	EventBus.tech_purchased.connect(func(_id: StringName, _l: int) -> void: _refresh())
	EventBus.state_loaded.connect(_refresh)


func open_modal() -> void:
	_refresh()
	_overlay.visible = true


func _build_ui() -> void:
	_overlay = ColorRect.new()
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.color = Color(0.08, 0.07, 0.06, 0.62)
	add_child(_overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(760.0, 620.0)
	panel.add_theme_stylebox_override("panel", ChineseTheme.make_scroll_panel_style())
	center.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	panel.add_child(vbox)

	# Header
	var header := HBoxContainer.new()
	vbox.add_child(header)

	var title := Label.new()
	title.text = "山海神通树 · 沧海轮回"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", ChineseTheme.VERMILION)
	header.add_child(title)

	var ess_icon := TextureRect.new()
	ess_icon.texture = TEX_ESSENCE
	ess_icon.custom_minimum_size = Vector2(34.0, 34.0)
	ess_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ess_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	header.add_child(ess_icon)

	_essence_label = Label.new()
	_essence_label.custom_minimum_size = Vector2(140.0, 0.0)
	_essence_label.add_theme_font_size_override("font_size", 20)
	_essence_label.add_theme_color_override("font_color", Color(0.16, 0.48, 0.56, 1.0))
	header.add_child(_essence_label)

	var close_btn := Button.new()
	close_btn.text = "关闭"
	close_btn.custom_minimum_size = Vector2(84.0, 38.0)
	ChineseTheme.apply_button_style(close_btn, 16)
	close_btn.pressed.connect(func() -> void: _overlay.visible = false)
	header.add_child(close_btn)

	# Tech nodes scroll list
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vbox.add_child(scroll)

	_nodes_container = VBoxContainer.new()
	_nodes_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_nodes_container.add_theme_constant_override("separation", 8)
	scroll.add_child(_nodes_container)

	# Prestige footer card
	var prestige_card := PanelContainer.new()
	prestige_card.add_theme_stylebox_override("panel", ChineseTheme.make_card_style())
	vbox.add_child(prestige_card)

	var p_row := HBoxContainer.new()
	p_row.add_theme_constant_override("separation", 14)
	prestige_card.add_child(p_row)

	_prestige_label = Label.new()
	_prestige_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_prestige_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_prestige_label.add_theme_font_size_override("font_size", 15)
	_prestige_label.add_theme_color_override("font_color", ChineseTheme.INK_DARK)
	p_row.add_child(_prestige_label)

	_prestige_btn = Button.new()
	_prestige_btn.text = "沧海轮回"
	_prestige_btn.custom_minimum_size = Vector2(150.0, 46.0)
	ChineseTheme.apply_button_style(_prestige_btn, 16)
	_prestige_btn.pressed.connect(_on_prestige_pressed)
	p_row.add_child(_prestige_btn)


func _refresh() -> void:
	if _nodes_container == null:
		return
	_essence_label.text = "海魂晶: %d" % GameState.sea_essence

	for child in _nodes_container.get_children():
		child.queue_free()

	for tech: TechNodeData in ContentRegistry.get_all_techs():
		_add_tech_card(tech)

	var reward := GameState.calc_prestige_reward()
	var reclaimed := GameState.get_reclaimed_oasis_count()
	if reward > 0:
		_prestige_label.text = "当前第 %d 世（已填平 %d 段绿洲）｜ 发动沧海轮回可结算 +%d 海魂晶，并永久提升 +35%% 全局填海倍率！" % [
			GameState.reincarnation_count + 1,
			reclaimed,
			reward,
		]
		_prestige_btn.disabled = false
		_prestige_btn.text = "轮回 (+%d 晶)" % reward
	else:
		_prestige_label.text = "当前第 %d 世（已填平 %d/6 段绿洲）｜ 至少填平 6 段绿洲后可发动沧海轮回结算海魂晶。" % [
			GameState.reincarnation_count + 1,
			reclaimed,
		]
		_prestige_btn.disabled = true
		_prestige_btn.text = "需填 6 段绿洲"


func _add_tech_card(tech: TechNodeData) -> void:
	var lvl := GameState.get_tech_level(tech.id)
	var unlocked := GameState.is_tech_unlocked(tech)
	var is_max := lvl >= tech.max_level
	var cost := GameState.calc_tech_cost(tech)

	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", ChineseTheme.make_card_style())
	_nodes_container.add_child(card)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	card.add_child(row)

	var icon := TextureRect.new()
	icon.texture = tech.icon_texture
	icon.custom_minimum_size = Vector2(52.0, 52.0)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(icon)

	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(info)

	var req_suffix := ""
	if not unlocked and tech.requires_id != &"":
		var parent_t := ContentRegistry.get_tech(tech.requires_id)
		req_suffix = " [需先参悟: %s]" % (parent_t.display_name if parent_t != null else str(tech.requires_id))

	var title := Label.new()
	title.text = "%s  Lv.%d/%d%s" % [tech.display_name, lvl, tech.max_level, req_suffix]
	title.add_theme_font_size_override("font_size", 17)
	title.add_theme_color_override("font_color", ChineseTheme.INK_DARK if unlocked else ChineseTheme.INK_MUTED)
	info.add_child(title)

	var desc := Label.new()
	desc.text = tech.description
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.add_theme_font_size_override("font_size", 13)
	desc.add_theme_color_override("font_color", ChineseTheme.INK_MUTED)
	info.add_child(desc)

	var btn := Button.new()
	if is_max:
		btn.text = "已圆满"
		btn.disabled = true
	elif not unlocked:
		btn.text = "未解锁"
		btn.disabled = true
	else:
		btn.text = "参悟 (%d晶)" % cost
		btn.disabled = GameState.sea_essence < cost
	btn.custom_minimum_size = Vector2(124.0, 42.0)
	btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ChineseTheme.apply_button_style(btn, 14)
	btn.pressed.connect(func() -> void: GameState.try_buy_tech(tech.id))
	row.add_child(btn)


func _on_prestige_pressed() -> void:
	if GameState.perform_prestige():
		SaveSystem.save_game()
		_overlay.visible = false
