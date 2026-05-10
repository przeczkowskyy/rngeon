extends Control

const NORMAL_COLOR   := Color(1.0, 1.0, 1.0, 1.0)
const SELECTED_COLOR := Color(1.0, 0.84, 0.0, 1.0)   # złoto-żółty
const DIM_COLOR      := Color(0.55, 0.55, 0.55, 1.0)

const MENU_OPTIONS: Array[String] = [
	"Rozpocznij Przygodę",
	"Wybór Bohatera",
	"Bestiariusz",
	"Ustawienia",
	"Wyjście do Windows",
]

# Rozmiary zoptymalizowane pod "Press Start 2P" (TTF pixel font).
# Dla VT323 użyj odpowiednio: 56 / 40 / 20
const SIZE_TITLE  := 26
const SIZE_MENU   := 18
const SIZE_FOOTER := 11

var _current_index: int = 0
var _labels: Array[Label] = []
var _font: Font = null
var _scale_tween: Tween = null


func _ready() -> void:
	_font = _load_pixel_font()
	_build_ui()
	call_deferred("_update_selection")  # czekamy na layout żeby size labeli był poprawny


# ── Ładowanie fontu ─────────────────────────────────────────────────────────

func _load_pixel_font() -> Font:
	var path := "res://fonts/pixel_font.ttf"
	if not ResourceLoader.exists(path):
		push_warning("Pixel font nie znaleziony: %s  →  używam domyślnego" % path)
		return null

	var f := load(path) as FontFile
	if f == null:
		return null

	# Pixel-perfect: wyłączamy wygładzanie i subpikselowe pozycjonowanie
	f = f.duplicate() as FontFile
	f.antialiasing             = TextServer.FONT_ANTIALIASING_NONE
	f.hinting                  = TextServer.HINTING_NONE
	f.subpixel_positioning     = TextServer.SUBPIXEL_POSITIONING_DISABLED
	f.oversampling             = 1.0
	return f


func _apply_font(label: Label, size: int) -> void:
	label.add_theme_font_size_override("font_size", size)
	if _font:
		label.add_theme_font_override("font", _font)


# ── Budowanie interfejsu ────────────────────────────────────────────────────

func _build_ui() -> void:
	_add_background()
	_add_title()
	_add_separator()
	_add_menu_items()
	_add_footer()


func _add_background() -> void:
	var bg := TextureRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.texture      = load("res://assets/backgrounds/bg_menu2.jpg")
	bg.expand_mode  = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	add_child(bg)

	# ciemna nakładka — poprawia czytelność tekstu
	var overlay := ColorRect.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.color = Color(0.0, 0.0, 0.0, 0.35)
	add_child(overlay)


func _add_title() -> void:
	var title := Label.new()
	title.text = "RNGeon"
	title.add_theme_color_override("font_color", Color.WHITE)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment   = VERTICAL_ALIGNMENT_CENTER
	title.set_anchors_preset(Control.PRESET_TOP_WIDE)
	title.offset_top    = 50.0
	title.offset_bottom = 118.0
	_apply_font(title, SIZE_TITLE)
	add_child(title)


func _add_separator() -> void:
	var line := ColorRect.new()
	line.color = Color(0.45, 0.38, 0.25, 0.8)
	line.set_anchors_preset(Control.PRESET_TOP_WIDE)
	line.offset_left   =  120.0
	line.offset_right  = -120.0
	line.offset_top    =  155.0
	line.offset_bottom =  158.0
	add_child(line)


func _add_menu_items() -> void:
	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 28)
	vbox.set_anchors_preset(Control.PRESET_CENTER)
	vbox.offset_left   = -350.0
	vbox.offset_top    = -130.0
	vbox.offset_right  =  350.0
	vbox.offset_bottom =  170.0
	add_child(vbox)

	for option in MENU_OPTIONS:
		var label := Label.new()
		label.text = option
		label.add_theme_color_override("font_color", NORMAL_COLOR)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_apply_font(label, SIZE_MENU)
		vbox.add_child(label)
		_labels.append(label)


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


# ── Obsługa wejścia ─────────────────────────────────────────────────────────

func _input(event: InputEvent) -> void:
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
			_current_index = _labels.size() - 1
			_update_selection()


func _navigate(direction: int) -> void:
	_current_index = (_current_index + direction + _labels.size()) % _labels.size()
	_update_selection()


func _update_selection() -> void:
	if _scale_tween:
		_scale_tween.kill()
	_scale_tween = create_tween().set_parallel(true)

	for i in range(_labels.size()):
		var label := _labels[i]
		label.pivot_offset = label.size / 2.0

		if i == _current_index:
			label.add_theme_color_override("font_color", SELECTED_COLOR)
			label.text = "> " + MENU_OPTIONS[i] + " <"
			_scale_tween.tween_property(label, "scale", Vector2(1.08, 1.08), 0.14) \
				.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
		else:
			label.add_theme_color_override("font_color", NORMAL_COLOR)
			label.text = MENU_OPTIONS[i]
			_scale_tween.tween_property(label, "scale", Vector2(1.0, 1.0), 0.10) \
				.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)


# ── Akcje menu ───────────────────────────────────────────────────────────────

func _activate_current() -> void:
	match _current_index:
		0: _start_game()
		1: _hero_selection()
		2: _bestiary()
		3: _settings()
		4: get_tree().quit()


func _start_game() -> void:
	get_tree().change_scene_to_file("res://scenes/DungeonEntry.tscn")


func _hero_selection() -> void:
	get_tree().change_scene_to_file("res://scenes/HeroSelection.tscn")


func _bestiary() -> void:
	# TODO: get_tree().change_scene_to_file("res://scenes/Bestiary.tscn")
	print("[Menu] Bestiariusz...")


func _settings() -> void:
	# TODO: get_tree().change_scene_to_file("res://scenes/Settings.tscn")
	print("[Menu] Ustawienia...")
