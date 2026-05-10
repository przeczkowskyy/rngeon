extends Control

const NORMAL_COLOR   := Color(1.0, 1.0, 1.0, 1.0)
const SELECTED_COLOR := Color(1.0, 0.84, 0.0, 1.0)
const DIM_COLOR      := Color(0.55, 0.55, 0.55, 1.0)

const SIZE_RANK   := 12
const SIZE_OPTION := 18
const SIZE_FOOTER := 11

const OPTIONS: Array[String] = ["Wkrocz", "Zawróć"]

var _current_index: int          = 1
var _option_labels: Array[Label] = []
var _font:          Font         = null
var _scale_tween:   Tween        = null

var _bg1:           TextureRect  = null
var _bg2:           TextureRect  = null
var _bg_tween:      Tween        = null
var _fade_overlay:  ColorRect    = null

var _entering:      bool         = false


func _ready() -> void:
	_font = _load_pixel_font()
	_build_ui()
	call_deferred("_deferred_init")


func _deferred_init() -> void:
	_update_selection()
	_do_fade_in()
	var hud := get_node_or_null("/root/HUDLayer")
	if hud:
		hud.show_hud()


# ── Font ────────────────────────────────────────────────────────────────────

func _load_pixel_font() -> Font:
	var path := "res://fonts/pixel_font.ttf"
	if not ResourceLoader.exists(path):
		push_warning("Pixel font nie znaleziony: %s" % path)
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


# ── UI ──────────────────────────────────────────────────────────────────────

func _build_ui() -> void:
	_add_background()
	_add_labels()
	_add_footer()
	_add_fade_overlay()


func _add_background() -> void:
	_bg1 = TextureRect.new()
	_bg1.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bg1.texture      = load("res://assets/backgrounds/entry1.png")
	_bg1.expand_mode  = TextureRect.EXPAND_IGNORE_SIZE
	_bg1.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	add_child(_bg1)

	_bg2 = TextureRect.new()
	_bg2.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bg2.texture      = load("res://assets/backgrounds/enrty2.png")
	_bg2.expand_mode  = TextureRect.EXPAND_IGNORE_SIZE
	_bg2.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_bg2.modulate.a   = 0.0
	add_child(_bg2)

	var overlay := ColorRect.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.color = Color(0.0, 0.0, 0.0, 0.28)
	add_child(overlay)


func _add_labels() -> void:
	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_END
	vbox.add_theme_constant_override("separation", 20)
	vbox.anchor_left   = 0.5
	vbox.anchor_right  = 0.5
	vbox.anchor_top    = 1.0
	vbox.anchor_bottom = 1.0
	vbox.offset_left   = -280.0
	vbox.offset_right  =  280.0
	vbox.offset_top    = -210.0
	vbox.offset_bottom =  -45.0
	add_child(vbox)

	var rank_lbl := Label.new()
	rank_lbl.text = "Loch rangi: I"
	rank_lbl.add_theme_color_override("font_color", DIM_COLOR)
	rank_lbl.horizontal_alignment  = HORIZONTAL_ALIGNMENT_CENTER
	rank_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_apply_font(rank_lbl, SIZE_RANK)
	vbox.add_child(rank_lbl)

	for i in range(OPTIONS.size()):
		var lbl := Label.new()
		lbl.text = OPTIONS[i]
		lbl.add_theme_color_override("font_color", NORMAL_COLOR)
		lbl.horizontal_alignment  = HORIZONTAL_ALIGNMENT_CENTER
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_apply_font(lbl, SIZE_OPTION)
		vbox.add_child(lbl)
		_option_labels.append(lbl)


func _add_footer() -> void:
	var version := Label.new()
	version.text = "v.0.1.0 Alpha"
	version.add_theme_color_override("font_color", DIM_COLOR)
	version.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	version.offset_left   =  16.0
	version.offset_top    = -34.0
	version.offset_right  =  240.0
	version.offset_bottom =  -8.0
	_apply_font(version, SIZE_FOOTER)
	add_child(version)

	var copyright := Label.new()
	copyright.text = "(C) 2026 TwojeImie"
	copyright.add_theme_color_override("font_color", DIM_COLOR)
	copyright.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	copyright.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	copyright.offset_left   = -260.0
	copyright.offset_top    =  -34.0
	copyright.offset_right  =  -16.0
	copyright.offset_bottom =   -8.0
	_apply_font(copyright, SIZE_FOOTER)
	add_child(copyright)


func _add_fade_overlay() -> void:
	_fade_overlay = ColorRect.new()
	_fade_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade_overlay.color        = Color(0.0, 0.0, 0.0, 1.0)
	_fade_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fade_overlay)


func _do_fade_in() -> void:
	var t := create_tween()
	t.tween_property(_fade_overlay, "modulate:a", 0.0, 0.55).set_ease(Tween.EASE_OUT)


# ── Input ────────────────────────────────────────────────────────────────────

func _input(event: InputEvent) -> void:
	if _entering:
		return
	if not event is InputEventKey:
		return
	if not event.pressed or event.echo:
		return

	match event.keycode:
		KEY_UP, KEY_W:
			_navigate(-1)
		KEY_DOWN, KEY_S:
			_navigate(1)
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			_activate_current()
		KEY_ESCAPE:
			_go_to_menu()


func _navigate(direction: int) -> void:
	_current_index = (_current_index + direction + OPTIONS.size()) % OPTIONS.size()
	_update_selection()


func _update_selection() -> void:
	if _scale_tween:
		_scale_tween.kill()
	_scale_tween = create_tween().set_parallel(true)

	for i in range(OPTIONS.size()):
		var label := _option_labels[i]
		label.pivot_offset = label.size / 2.0

		if i == _current_index:
			label.add_theme_color_override("font_color", SELECTED_COLOR)
			label.text = "> " + OPTIONS[i] + " <"
			_scale_tween.tween_property(label, "scale", Vector2(1.08, 1.08), 0.14) \
				.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
		else:
			label.add_theme_color_override("font_color", NORMAL_COLOR)
			label.text = OPTIONS[i]
			_scale_tween.tween_property(label, "scale", Vector2(1.0, 1.0), 0.10) \
				.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)

	_update_background()


func _update_background() -> void:
	if _bg_tween:
		_bg_tween.kill()
	_bg_tween = create_tween()
	var target: float = 1.0 if _current_index == 0 else 0.0
	_bg_tween.tween_property(_bg2, "modulate:a", target, 0.40).set_ease(Tween.EASE_OUT)


func _activate_current() -> void:
	match _current_index:
		0: _enter_dungeon()
		1: _go_to_menu()


func _enter_dungeon() -> void:
	_entering = true

	var vp    := get_viewport_rect().size
	var pivot := Vector2(vp.x * 0.50, vp.y * 0.48)
	_bg1.pivot_offset = pivot
	_bg2.pivot_offset = pivot

	var fade := ColorRect.new()
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade.color        = Color(0.0, 0.0, 0.0, 1.0)
	fade.modulate.a   = 0.0
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fade)

	var t := create_tween()
	t.set_parallel(true)
	t.tween_property(_bg1, "scale", Vector2(4.0, 4.0), 1.6) \
		.set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	t.tween_property(_bg2, "scale", Vector2(4.0, 4.0), 1.6) \
		.set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	t.tween_property(fade, "modulate:a", 1.0, 1.2).set_ease(Tween.EASE_IN)
	await t.finished

	get_tree().change_scene_to_file("res://scenes/DungeonLevel.tscn")


func _go_to_menu() -> void:
	var hud := get_node_or_null("/root/HUDLayer")
	if hud:
		hud.hide_hud()
	get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")
