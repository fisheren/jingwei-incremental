extends Node

var _sea_world: SeaWorld
var _hud: MainHUD
var _shop_panel: ShopPanel
var _skill_bar: SkillBar
var _tech_modal: TechTreeModal
var _clear_modal: StageClearModal


func _ready() -> void:
	_sea_world = SeaWorld.new()
	add_child(_sea_world)

	_hud = MainHUD.new()
	add_child(_hud)

	_shop_panel = ShopPanel.new()
	add_child(_shop_panel)

	_skill_bar = SkillBar.new()
	add_child(_skill_bar)

	_tech_modal = TechTreeModal.new()
	add_child(_tech_modal)

	_clear_modal = StageClearModal.new()
	add_child(_clear_modal)

	_hud.toggle_shop_requested.connect(func() -> void:
		var opened := _shop_panel.toggle_open()
		_hud.set_shop_open_state(opened)
	)
	_hud.focus_frontier_requested.connect(func() -> void:
		_sea_world.focus_camera_on_frontier()
	)
	_hud.open_tech_tree_requested.connect(func() -> void:
		_tech_modal.open_modal()
	)

	SaveSystem.load_game()
