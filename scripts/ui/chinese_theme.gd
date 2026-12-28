class_name ChineseTheme
extends RefCounted

const TEX_PANEL_SCROLL := preload("res://assets/sprites/ui/ui_panel_scroll.png")
const TEX_TOPBAR_SCROLL := preload("res://assets/sprites/ui/ui_topbar_scroll.png")
const TEX_CARD_BG := preload("res://assets/sprites/ui/ui_card_bg.png")
const TEX_BTN_NORMAL := preload("res://assets/sprites/ui/ui_btn_normal.png")
const TEX_BTN_HOVER := preload("res://assets/sprites/ui/ui_btn_hover.png")
const TEX_BTN_PRESSED := preload("res://assets/sprites/ui/ui_btn_pressed.png")
const TEX_BTN_DISABLED := preload("res://assets/sprites/ui/ui_btn_disabled.png")
const TEX_TAB_ACTIVE := preload("res://assets/sprites/ui/ui_tab_active.png")
const TEX_TAB_INACTIVE := preload("res://assets/sprites/ui/ui_tab_inactive.png")
const TEX_PROG_BG := preload("res://assets/sprites/ui/ui_progress_bg.png")
const TEX_PROG_FILL := preload("res://assets/sprites/ui/ui_progress_fill.png")

const INK_DARK := Color(0.20, 0.15, 0.11, 1.0)
const INK_MUTED := Color(0.40, 0.34, 0.28, 1.0)
const VERMILION := Color(0.72, 0.24, 0.18, 1.0)
const GOLD_DEEP := Color(0.64, 0.43, 0.12, 1.0)
const CREAM_LIGHT := Color(0.99, 0.97, 0.91, 1.0)


static func _make_nine_patch(tex: Texture2D, margin: float, pad_x: float, pad_y: float) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = tex
	sb.texture_margin_left = margin
	sb.texture_margin_top = margin
	sb.texture_margin_right = margin
	sb.texture_margin_bottom = margin
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	return sb


static func make_scroll_panel_style() -> StyleBoxTexture:
	return _make_nine_patch(TEX_PANEL_SCROLL, 28.0, 16.0, 14.0)


static func make_topbar_style() -> StyleBoxTexture:
	return _make_nine_patch(TEX_TOPBAR_SCROLL, 20.0, 16.0, 10.0)


static func make_card_style() -> StyleBoxTexture:
	return _make_nine_patch(TEX_CARD_BG, 14.0, 10.0, 9.0)


static func apply_button_style(btn: Button, font_size: int = 16) -> void:
	btn.add_theme_stylebox_override("normal", _make_nine_patch(TEX_BTN_NORMAL, 12.0, 12.0, 6.0))
	btn.add_theme_stylebox_override("hover", _make_nine_patch(TEX_BTN_HOVER, 12.0, 12.0, 6.0))
	btn.add_theme_stylebox_override("pressed", _make_nine_patch(TEX_BTN_PRESSED, 12.0, 12.0, 6.0))
	btn.add_theme_stylebox_override("disabled", _make_nine_patch(TEX_BTN_DISABLED, 12.0, 12.0, 6.0))
	btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	btn.add_theme_font_size_override("font_size", font_size)
	btn.add_theme_color_override("font_color", CREAM_LIGHT)
	btn.add_theme_color_override("font_hover_color", Color(1.0, 0.98, 0.86, 1.0))
	btn.add_theme_color_override("font_pressed_color", Color(0.95, 0.92, 0.82, 1.0))
	btn.add_theme_color_override("font_disabled_color", Color(0.48, 0.44, 0.38, 0.85))


static func apply_tab_style(btn: Button, is_active: bool) -> void:
	var tex := TEX_TAB_ACTIVE if is_active else TEX_TAB_INACTIVE
	var sb := _make_nine_patch(tex, 10.0, 8.0, 6.0)
	btn.add_theme_stylebox_override("normal", sb)
	btn.add_theme_stylebox_override("hover", sb)
	btn.add_theme_stylebox_override("pressed", sb)
	btn.add_theme_stylebox_override("disabled", sb)
	btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	btn.add_theme_font_size_override("font_size", 15)
	var txt_col := CREAM_LIGHT if is_active else INK_DARK
	btn.add_theme_color_override("font_color", txt_col)
	btn.add_theme_color_override("font_hover_color", txt_col)
	btn.add_theme_color_override("font_disabled_color", txt_col)


static func apply_progress_bar_style(bar: ProgressBar) -> void:
	bar.add_theme_stylebox_override("background", _make_nine_patch(TEX_PROG_BG, 8.0, 2.0, 2.0))
	bar.add_theme_stylebox_override("fill", _make_nine_patch(TEX_PROG_FILL, 8.0, 2.0, 2.0))
