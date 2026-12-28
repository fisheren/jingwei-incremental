class_name ShopPanel
extends CanvasLayer

const PANEL_WIDTH := 515.0

var is_open: bool = true

var _drawer: PanelContainer
var _tab_buttons: Array[Button] = []
var _slot_info_label: Label
var _list_container: VBoxContainer
var _current_tab: int = 0 # 0 = upgrades, 1 = birds, 2 = materials, 3 = buildings, 4 = relics


func _ready() -> void:
	layer = 12
	_build_ui()
	_connect_events()
	_rebuild_list()


func _build_ui() -> void:
	_drawer = PanelContainer.new()
	_drawer.anchor_left = 1.0
	_drawer.anchor_right = 1.0
	_drawer.anchor_top = 0.0
	_drawer.anchor_bottom = 0.0
	# Compact drawer sitting gracefully in upper-right sky so the deep East Sea below stays 100% unobstructed!
	_drawer.offset_left = -PANEL_WIDTH - 18.0
	_drawer.offset_right = -18.0
	_drawer.offset_top = 92.0
	_drawer.offset_bottom = 576.0
	_drawer.add_theme_stylebox_override("panel", ChineseTheme.make_scroll_panel_style())
	add_child(_drawer)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	_drawer.add_child(vbox)

	var tab_bar := HBoxContainer.new()
	tab_bar.add_theme_constant_override("separation", 6)
	vbox.add_child(tab_bar)

	var tab_names := ["自身强化", "召唤帮手", "填料进阶", "绿洲建设", "上古法宝"]
	for i in range(tab_names.size()):
		var btn := Button.new()
		btn.text = tab_names[i]
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0.0, 38.0)
		var idx := i
		btn.pressed.connect(func() -> void: _select_tab(idx))
		tab_bar.add_child(btn)
		_tab_buttons.append(btn)

	_slot_info_label = Label.new()
	_slot_info_label.visible = false
	_slot_info_label.add_theme_font_size_override("font_size", 14)
	_slot_info_label.add_theme_color_override("font_color", ChineseTheme.VERMILION)
	vbox.add_child(_slot_info_label)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vbox.add_child(scroll)

	_list_container = VBoxContainer.new()
	_list_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list_container.add_theme_constant_override("separation", 8)
	scroll.add_child(_list_container)


func _connect_events() -> void:
	EventBus.willpower_changed.connect(func(_a: float) -> void: _rebuild_list())
	EventBus.bird_purchased.connect(func(_id: StringName, _c: int) -> void: _rebuild_list())
	EventBus.building_purchased.connect(func(_id: StringName, _c: int, _s: int) -> void: _rebuild_list())
	EventBus.upgrade_purchased.connect(func(_id: StringName, _l: int) -> void: _rebuild_list())
	EventBus.material_equipped.connect(func(_id: StringName) -> void: _rebuild_list())
	EventBus.relics_changed.connect(_rebuild_list)
	EventBus.segment_updated.connect(func(_i: int, _c: float, _m: float, p: int) -> void:
		if p == GameEnums.SegmentPhase.OASIS and _current_tab == 3:
			_rebuild_list()
	)
	EventBus.state_loaded.connect(_rebuild_list)


func toggle_open() -> bool:
	is_open = not is_open
	var target_left := (-PANEL_WIDTH - 18.0) if is_open else 22.0
	var target_right := -18.0 if is_open else (PANEL_WIDTH + 22.0)
	var tween := create_tween().set_parallel(true)
	tween.tween_property(_drawer, "offset_left", target_left, 0.24).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(_drawer, "offset_right", target_right, 0.24).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	return is_open


func _select_tab(index: int) -> void:
	_current_tab = index
	_rebuild_list()


func _rebuild_list() -> void:
	if _list_container == null:
		return
	for i in range(_tab_buttons.size()):
		var is_active := (i == _current_tab)
		_tab_buttons[i].disabled = is_active
		ChineseTheme.apply_tab_style(_tab_buttons[i], is_active)

	for child in _list_container.get_children():
		child.queue_free()

	_slot_info_label.visible = (_current_tab == 3 or _current_tab == 4)
	if _current_tab == 3:
		var total_oasis := GameState.get_reclaimed_oasis_count()
		var used := GameState.placed_buildings.size()
		var free_slots := maxi(0, total_oasis - used)
		_slot_info_label.text = "已填平绿洲: %d 段 ｜ 可建造空位: %d（相邻建筑可触发协同 ×2）" % [total_oasis, free_slots]
	elif _current_tab == 4:
		_slot_info_label.text = "已装备法宝: %d / %d ｜ 挖掘深海沉箱可解锁更多流派法宝" % [GameState.equipped_relics.size(), GameState.MAX_EQUIPPED_RELICS]

	match _current_tab:
		0:
			for u: UpgradeData in ContentRegistry.get_all_upgrades():
				_add_upgrade_card(u)
		1:
			for b: BirdData in ContentRegistry.get_all_birds():
				if b.is_starter_bird:
					continue
				_add_bird_card(b)
		2:
			for m: MaterialData in ContentRegistry.get_all_materials():
				_add_material_card(m)
		3:
			for bld: BuildingData in ContentRegistry.get_all_buildings():
				_add_building_card(bld)
		4:
			for r: RelicData in ContentRegistry.get_all_relics():
				_add_relic_card(r)


func _add_upgrade_card(u: UpgradeData) -> void:
	var lvl := GameState.get_upgrade_level(u.id)
	var is_max := lvl >= u.max_level
	var cost := EconomyCalculator.calc_cost(u.base_cost, u.cost_growth_rate, lvl)
	var btn_text := "已满级" if is_max else "升级 (%s)" % NumberFormatter.format_number(cost)
	var can_afford := (not is_max) and (GameState.willpower >= cost)
	var title := "%s  Lv.%d/%d" % [u.display_name, lvl, u.max_level]
	_create_card(u.icon_texture, title, u.description, btn_text, can_afford, func() -> void:
		GameState.try_buy_upgrade(u.id)
	)


func _add_bird_card(b: BirdData) -> void:
	var count := GameState.get_bird_count(b.id)
	var is_max := b.max_count > 0 and count >= b.max_count
	var cost := EconomyCalculator.calc_cost(b.base_cost, b.cost_growth_rate, count)
	var btn_text := "已满编" if is_max else "召唤 (%s)" % NumberFormatter.format_number(cost)
	var can_afford := (not is_max) and (GameState.willpower >= cost)
	var title := "%s  ×%d" % [b.display_name, count]
	_create_card(b.sprite_texture, title, b.description, btn_text, can_afford, func() -> void:
		GameState.try_buy_bird(b.id)
	)


func _add_material_card(m: MaterialData) -> void:
	var unlocked := GameState.is_material_unlocked(m.id)
	var equipped := GameState.equipped_material_id == m.id
	var btn_text := ""
	var enabled := false
	if equipped:
		btn_text = "已装备"
		enabled = false
	elif unlocked:
		btn_text = "装备"
		enabled = true
	else:
		btn_text = "解锁 (%s)" % NumberFormatter.format_number(m.unlock_cost)
		enabled = GameState.willpower >= m.unlock_cost

	var subtitle := "%s\n基础填海 %s ｜ 愿力倍率 ×%.1f" % [
		m.description,
		NumberFormatter.format_number(m.base_fill_amount),
		m.willpower_per_fill,
	]
	_create_card(m.sprite_texture, m.display_name, subtitle, btn_text, enabled, func() -> void:
		GameState.try_unlock_and_equip_material(m.id)
	)


func _add_building_card(bld: BuildingData) -> void:
	var count := GameState.get_building_count(bld.id)
	var is_max := bld.max_count > 0 and count >= bld.max_count
	var has_slot := GameState.get_free_oasis_segment() >= 0
	var cost := EconomyCalculator.calc_cost(bld.base_cost, bld.cost_growth_rate, count)
	var btn_text := ""
	var enabled := false
	if is_max:
		btn_text = "已满建"
	elif not has_slot:
		btn_text = "需先填绿洲"
	else:
		btn_text = "建造 (%s)" % NumberFormatter.format_number(cost)
		enabled = GameState.willpower >= cost
	var title := "%s  ×%d/%d" % [bld.display_name, count, bld.max_count]
	_create_card(bld.sprite_texture, title, bld.description, btn_text, enabled, func() -> void:
		GameState.try_buy_building(bld.id)
	)


func _add_relic_card(r: RelicData) -> void:
	var unlocked := GameState.is_relic_unlocked(r.id)
	var equipped := GameState.is_relic_equipped(r.id)
	var btn_text := ""
	var enabled := false
	if not unlocked:
		btn_text = "深海未掘"
		enabled = false
	elif equipped:
		btn_text = "卸下"
		enabled = true
	else:
		btn_text = "装备" if GameState.equipped_relics.size() < GameState.MAX_EQUIPPED_RELICS else "槽位已满"
		enabled = GameState.equipped_relics.size() < GameState.MAX_EQUIPPED_RELICS
	var title := "%s [%s]" % [r.display_name, r.archetype_tag]
	_create_card(r.icon_texture, title, r.description, btn_text, enabled, func() -> void:
		GameState.toggle_equip_relic(r.id)
	)


func _create_card(
	tex: Texture2D,
	title_text: String,
	desc_text: String,
	button_text: String,
	button_enabled: bool,
	on_click: Callable
) -> void:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", ChineseTheme.make_card_style())
	_list_container.add_child(card)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	card.add_child(row)

	var icon := TextureRect.new()
	icon.texture = tex
	icon.custom_minimum_size = Vector2(54.0, 54.0)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(icon)

	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(info)

	var title := Label.new()
	title.text = title_text
	title.add_theme_font_size_override("font_size", 17)
	title.add_theme_color_override("font_color", ChineseTheme.INK_DARK)
	info.add_child(title)

	var desc := Label.new()
	desc.text = desc_text
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.add_theme_font_size_override("font_size", 13)
	desc.add_theme_color_override("font_color", ChineseTheme.INK_MUTED)
	info.add_child(desc)

	var btn := Button.new()
	btn.text = button_text
	btn.disabled = not button_enabled
	btn.custom_minimum_size = Vector2(108.0, 42.0)
	btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ChineseTheme.apply_button_style(btn, 14)
	btn.pressed.connect(on_click)
	row.add_child(btn)
