extends Control

const NORMAL_COLOR   := Color(1.0, 1.0, 1.0, 1.0)
const SELECTED_COLOR := Color(1.0, 0.84, 0.0, 1.0)
const DIM_COLOR      := Color(0.55, 0.55, 0.55, 1.0)
const GOLD_BORDER    := Color(1.0, 0.84, 0.0,  1.0)

const SIZE_OPTION := 18

const OPT_ITEMS: Array[String] = ["Powrót", "Ustawienia", "Powrót do menu"]

var _font:           Font  = null
var _opcje_label:    Label = null
var _idle_tween:     Tween = null
var _opcje_hovering: bool  = false

var _options_open:   bool  = false
var _closing:        bool  = false
var _menu_index:     int   = 0
var _scale_tween:    Tween = null

var _opt_root:       Control        = null
var _overlay:        ColorRect      = null
var _opt_panel:      PanelContainer = null
var _opt_labels:     Array[Label]   = []
var _overlay_tween:  Tween          = null


func _ready() -> void:
	_font = _load_pixel_font()
	_build_bg()
	_build_opcje_label()
	_build_options_overlay()
	call_deferred("_deferred_init")


func _deferred_init() -> void:
	_opcje_label.pivot_offset = _opcje_label.size / 2.0
	_opt_panel.pivot_offset   = _opt_panel.size   / 2.0
	_opt_root.visible = false
	_update_opt_selection()
	_start_idle()


# ── Font ────────────────────────────────────────────────────────────────────

func _load_pixel_font() -> Font:
	var path := "res://fonts/pixel_font.ttf"
	if not ResourceLoader.exists(path):
		return null
	var f := load(path) as FontFile
	if f == null:
		return null
	f = f.duplicate() as FontFile
	f.antialiasing         = TextServer.FONT_ANTIALIASING_NONE
	f.hinting              = TextServer.HINTING_NONE
	f.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	f.oversampling         = 1.0
	return f


func _apply_font(label: Label, size: int) -> void:
	label.add_theme_font_size_override("font_size", size)
	if _font:
		label.add_theme_font_override("font", _font)


# ── Background ───────────────────────────────────────────────────────────────

func _build_bg() -> void:
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.04, 0.03, 0.05, 1.0)
	add_child(bg)


# ── "Opcje" label ────────────────────────────────────────────────────────────

func _build_opcje_label() -> void:
	# Layer 11 renders above HUDLayer (layer 10)
	var ui_layer := CanvasLayer.new()
	ui_layer.layer = 11
	add_child(ui_layer)

	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_layer.add_child(root)

	_opcje_label = Label.new()
	_opcje_label.text = "Opcje"
	_opcje_label.add_theme_color_override("font_color", SELECTED_COLOR)
	_opcje_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# Positioned just below the HUD panel (HUD offset_bottom = -42 → bottom at y=678)
	_opcje_label.anchor_left   = 0.0
	_opcje_label.anchor_right  = 0.0
	_opcje_label.anchor_top    = 1.0
	_opcje_label.anchor_bottom = 1.0
	_opcje_label.offset_left   =  12.0
	_opcje_label.offset_right  = 218.0
	_opcje_label.offset_top    = -40.0
	_opcje_label.offset_bottom =  -8.0
	_opcje_label.mouse_filter  = Control.MOUSE_FILTER_STOP
	_apply_font(_opcje_label, SIZE_OPTION)
	root.add_child(_opcje_label)

	_opcje_label.gui_input.connect(_on_opcje_input)
	_opcje_label.mouse_entered.connect(_on_opcje_hover_enter)
	_opcje_label.mouse_exited.connect(_on_opcje_hover_exit)


func _start_idle() -> void:
	if _idle_tween:
		_idle_tween.kill()
	_idle_tween = create_tween().set_loops()
	_idle_tween.tween_property(_opcje_label, "scale", Vector2(1.05, 1.05), 0.9) \
		.set_ease(Tween.EASE_IN_OUT)
	_idle_tween.tween_property(_opcje_label, "scale", Vector2(1.0, 1.0), 0.9) \
		.set_ease(Tween.EASE_IN_OUT)


func _on_opcje_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed \
	   and event.button_index == MOUSE_BUTTON_LEFT:
		_open_options()


func _on_opcje_hover_enter() -> void:
	_opcje_hovering = true
	if _idle_tween:
		_idle_tween.kill()
	_opcje_label.pivot_offset = _opcje_label.size / 2.0
	var t := create_tween()
	t.tween_property(_opcje_label, "scale", Vector2(1.12, 1.12), 0.12) \
		.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)


func _on_opcje_hover_exit() -> void:
	_opcje_hovering = false
	var t := create_tween()
	t.tween_property(_opcje_label, "scale", Vector2(1.0, 1.0), 0.10).set_ease(Tween.EASE_OUT)
	await t.finished
	if not _opcje_hovering:
		_start_idle()


# ── Options overlay ──────────────────────────────────────────────────────────

func _build_options_overlay() -> void:
	var opt_layer := CanvasLayer.new()
	opt_layer.layer = 20
	add_child(opt_layer)

	_opt_root = Control.new()
	_opt_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_opt_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	opt_layer.add_child(_opt_root)

	# Dark overlay simulating background blur
	_overlay = ColorRect.new()
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.color        = Color(0.0, 0.0, 0.08, 0.80)
	_overlay.modulate.a   = 0.0
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_opt_root.add_child(_overlay)

	# Options panel (centered)
	var style := StyleBoxFlat.new()
	style.bg_color               = Color(0.04, 0.04, 0.08, 0.93)
	style.border_color           = GOLD_BORDER
	style.border_width_left      = 2
	style.border_width_right     = 2
	style.border_width_top       = 2
	style.border_width_bottom    = 2
	style.corner_radius_top_left     = 6
	style.corner_radius_top_right    = 6
	style.corner_radius_bottom_left  = 6
	style.corner_radius_bottom_right = 6
	style.content_margin_left    = 60.0
	style.content_margin_right   = 60.0
	style.content_margin_top     = 40.0
	style.content_margin_bottom  = 40.0

	_opt_panel = PanelContainer.new()
	_opt_panel.add_theme_stylebox_override("panel", style)
	_opt_panel.custom_minimum_size = Vector2(380.0, 0.0)
	_opt_panel.anchor_left   = 0.5
	_opt_panel.anchor_right  = 0.5
	_opt_panel.anchor_top    = 0.5
	_opt_panel.anchor_bottom = 0.5
	_opt_panel.offset_left   = -190.0
	_opt_panel.offset_right  =  190.0
	_opt_panel.offset_top    = -140.0
	_opt_panel.offset_bottom =  140.0
	_opt_panel.modulate.a    = 0.0
	_opt_panel.scale         = Vector2(0.85, 0.85)
	_opt_root.add_child(_opt_panel)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 28)
	_opt_panel.add_child(vbox)

	_opt_labels.clear()
	for item in OPT_ITEMS:
		var lbl := Label.new()
		lbl.text = item
		lbl.add_theme_color_override("font_color", NORMAL_COLOR)
		lbl.horizontal_alignment  = HORIZONTAL_ALIGNMENT_CENTER
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_apply_font(lbl, SIZE_OPTION)
		vbox.add_child(lbl)
		_opt_labels.append(lbl)


func _open_options() -> void:
	if _options_open or _closing:
		return
	_options_open = true
	_menu_index   = 0
	_opt_root.visible = true
	_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_update_opt_selection()

	if _overlay_tween:
		_overlay_tween.kill()
	_overlay_tween = create_tween()
	_overlay_tween.set_parallel(true)
	_overlay_tween.tween_property(_overlay, "modulate:a", 1.0, 0.22).set_ease(Tween.EASE_OUT)
	_overlay_tween.tween_property(_opt_panel, "modulate:a", 1.0, 0.20).set_ease(Tween.EASE_OUT)
	_overlay_tween.tween_property(_opt_panel, "scale", Vector2(1.0, 1.0), 0.20) \
		.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)


func _close_options() -> void:
	if not _options_open or _closing:
		return
	_closing = true

	if _overlay_tween:
		_overlay_tween.kill()
	_overlay_tween = create_tween()
	_overlay_tween.set_parallel(true)
	_overlay_tween.tween_property(_overlay, "modulate:a", 0.0, 0.15).set_ease(Tween.EASE_IN)
	_overlay_tween.tween_property(_opt_panel, "modulate:a", 0.0, 0.12).set_ease(Tween.EASE_IN)
	_overlay_tween.tween_property(_opt_panel, "scale", Vector2(0.85, 0.85), 0.15) \
		.set_ease(Tween.EASE_IN)
	await _overlay_tween.finished

	_opt_root.visible = false
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_options_open = false
	_closing      = false


func _update_opt_selection() -> void:
	if _scale_tween:
		_scale_tween.kill()
	_scale_tween = create_tween().set_parallel(true)

	for i in range(_opt_labels.size()):
		var lbl := _opt_labels[i]
		lbl.pivot_offset = lbl.size / 2.0
		if i == _menu_index:
			lbl.add_theme_color_override("font_color", SELECTED_COLOR)
			lbl.text = "> " + OPT_ITEMS[i] + " <"
			_scale_tween.tween_property(lbl, "scale", Vector2(1.08, 1.08), 0.14) \
				.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
		else:
			lbl.add_theme_color_override("font_color", NORMAL_COLOR)
			lbl.text = OPT_ITEMS[i]
			_scale_tween.tween_property(lbl, "scale", Vector2(1.0, 1.0), 0.10) \
				.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)


# ── Input ────────────────────────────────────────────────────────────────────

func _input(event: InputEvent) -> void:
	if not event is InputEventKey:
		return
	if not event.pressed or event.echo:
		return

	if _options_open:
		match event.keycode:
			KEY_UP, KEY_W:
				_menu_index = (_menu_index - 1 + OPT_ITEMS.size()) % OPT_ITEMS.size()
				_update_opt_selection()
			KEY_DOWN, KEY_S:
				_menu_index = (_menu_index + 1) % OPT_ITEMS.size()
				_update_opt_selection()
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
				_activate_opt()
			KEY_ESCAPE:
				_close_options()
	else:
		match event.keycode:
			KEY_ESCAPE:
				_open_options()


func _activate_opt() -> void:
	match _menu_index:
		0: _close_options()
		1: pass                  # Ustawienia — TODO
		2: _return_to_menu()


func _return_to_menu() -> void:
	var hud := get_node_or_null("/root/HUDLayer")
	if hud:
		hud.hide_hud()
	get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")
