extends Control

const NORMAL_COLOR   := Color(1.0, 1.0, 1.0, 1.0)
const SELECTED_COLOR := Color(1.0, 0.84, 0.0, 1.0)
const DIM_COLOR      := Color(0.55, 0.55, 0.55, 1.0)
const DIM_MODULATE   := Color(0.40, 0.40, 0.40, 0.75)
const GOLD_MODULATE  := Color(1.0,  0.88, 0.35, 1.0)
const GOLD_BORDER    := Color(1.0,  0.84, 0.0,  1.0)
const SPRITE_SCALE     := Vector2(0.70, 0.70)
const SPRITE_SCALE_SEL := Vector2(0.742, 0.742)

const SIZE_TITLE        := 26
const SIZE_SUBTITLE     := 14
const SIZE_HERO         := 18
const SIZE_FOOTER       := 11
const SIZE_POPUP_TITLE  := 13
const SIZE_POPUP_STAT   := 10

# Wartości stat w kolejności STAT_KEYS
const STAT_COLORS: Array[Color] = [
	Color(0.537, 0.259, 0.18, 1.0),  # Zdrowie      — HP
	Color(0.628, 0.439, 0.196, 1.0),  # Obrazenia    — DAMAGE
	Color(0.42, 0.41, 0.37, 1.0),  # Pancerz      — ARMOR
	Color(0.48, 0.30, 0.62, 1.0),  # Magia        — MAGIC
	Color(0.228, 0.306, 0.449, 1.0),  # Mana         — MANA
	Color(0.281, 0.357, 0.085, 1.0),  # Unik         — DODGE
	Color(0.561, 0.424, 0.194, 1.0),  # Kryt. Szansa — CRIT
]

# Wymiary popupa dopasowane do popup_stats.png
const POPUP_W       := 255.0
const POPUP_H       := 336.0
const POPUP_SHIFT_Y := -25.0  # przesuń w górę od centrum ekranu
const STAT_ROW      := 29.0   # wysokość wiersza
const RIGHT_PAD     := 50.0   # margines od prawej krawędzi

# offset_top każdego wiersza — edytuj niezależnie
const STAT_Y: Array[float] = [
	88.0,   # Zdrowie
	116.0,  # Obrazenia
	143.0,  # Pancerz
	172.0,  # Magia
	201.0,  # Mana
	228.0,  # Unik
	257.0,  # Kryt. Szansa
]

const HEROES: Array[String] = ["Wojownik", "Mag", "Rogue"]

const STAT_KEYS: Array[String] = [
	"Zdrowie", "Obrazenia", "Pancerz", "Magia", "Mana", "Unik", "Kryt. Szansa"
]

const HERO_STATS: Array[Dictionary] = [
	# Wojownik
	{"Zdrowie": "23", "Obrazenia": "1-3", "Pancerz": "10",
	 "Magia": "5",    "Mana": "50",      "Unik": "10%",  "Kryt. Szansa": "5%"},
	# Mag
	{"Zdrowie": "15",  "Obrazenia": "1-2", "Pancerz": "4",
	 "Magia": "12",   "Mana": "70",     "Unik": "10%", "Kryt. Szansa": "15%"},
	# Rogue
	{"Zdrowie": "18",  "Obrazenia": "2-3", "Pancerz": "5",
	 "Magia": "6",   "Mana": "30",      "Unik": "20%", "Kryt. Szansa": "10%"},
]

var _current_index:     int          = 0
var _hero_labels:       Array[Label] = []
var _hero_sprites:      Array[Control] = []
var _font:              Font         = null
var _scale_tween:       Tween        = null

var _stat_popup:       Control      = null
var _popup_val_labels: Array[Label] = []
var _popup_tween:      Tween        = null


func _ready() -> void:
	_font = _load_pixel_font()
	_build_ui()
	call_deferred("_update_selection")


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


func _abbrev_number(n: float) -> String:
	if n >= 1_000_000_000_000.0:
		var v := n / 1_000_000_000_000.0
		return ("%.1f" % v).rstrip("0").rstrip(".") + "T"
	if n >= 1_000_000_000.0:
		var v := n / 1_000_000_000.0
		return ("%.1f" % v).rstrip("0").rstrip(".") + "G"
	if n >= 1_000_000.0:
		var v := n / 1_000_000.0
		return ("%.1f" % v).rstrip("0").rstrip(".") + "M"
	if n >= 1_000.0:
		var v := n / 1_000.0
		return ("%.1f" % v).rstrip("0").rstrip(".") + "K"
	return str(int(n))


func _format_stat_value(val: String) -> String:
	if val.ends_with("%"):
		return val
	if "-" in val:
		var parts := val.split("-", false, 2)
		if parts.size() == 2 and parts[0].is_valid_int() and parts[1].is_valid_int():
			return _abbrev_number(float(parts[0])) + "-" + _abbrev_number(float(parts[1]))
	if val.is_valid_int():
		return _abbrev_number(float(val))
	if val.is_valid_float():
		return _abbrev_number(float(val))
	return val


# ── UI ──────────────────────────────────────────────────────────────────────

func _build_ui() -> void:
	_add_background()
	_add_title()
	_add_separator()
	_add_heroes()
	_add_footer()
	_create_stat_popup()   # popup zawsze na wierzchu (ostatni child)


func _add_background() -> void:
	var bg := TextureRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.texture      = load("res://assets/backgrounds/hero_bg.png")
	bg.expand_mode  = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	add_child(bg)

	var overlay := ColorRect.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.color = Color(0.0, 0.0, 0.0, 0.30)
	add_child(overlay)


func _add_title() -> void:
	var title := Label.new()
	title.text = "Wybór Bohatera"
	title.add_theme_color_override("font_color", Color.WHITE)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment   = VERTICAL_ALIGNMENT_CENTER
	title.set_anchors_preset(Control.PRESET_TOP_WIDE)
	title.offset_top    = 28.0
	title.offset_bottom = 85.0
	_apply_font(title, SIZE_TITLE)
	add_child(title)


func _add_separator() -> void:
	var line := ColorRect.new()
	line.color = Color(0.45, 0.38, 0.25, 0.8)
	line.set_anchors_preset(Control.PRESET_TOP_WIDE)
	line.offset_left   =  120.0
	line.offset_right  = -120.0
	line.offset_top    =  92.0
	line.offset_bottom =  95.0
	add_child(line)



func _add_heroes() -> void:
	var hbox := HBoxContainer.new()
	hbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	hbox.offset_left   =  170.0
	hbox.offset_right  = -170.0
	hbox.offset_top    =  145.0
	hbox.offset_bottom =  -50.0
	hbox.add_theme_constant_override("separation", 16)
	add_child(hbox)

	var hero_paths := ["res://assets/characters/warrior.png", "res://assets/characters/mage.png", "res://assets/characters/rogue.png"]

	for i in range(HEROES.size()):
		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.size_flags_vertical   = Control.SIZE_EXPAND_FILL
		col.alignment = BoxContainer.ALIGNMENT_BEGIN
		col.add_theme_constant_override("separation", 10)
		hbox.add_child(col)

		var label := Label.new()
		label.text = HEROES[i]
		label.add_theme_color_override("font_color", NORMAL_COLOR)
		label.horizontal_alignment  = HORIZONTAL_ALIGNMENT_CENTER
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_apply_font(label, SIZE_HERO)
		col.add_child(label)
		_hero_labels.append(label)

		var sprite := TextureRect.new()
		sprite.texture      = load(hero_paths[i])
		sprite.expand_mode  = TextureRect.EXPAND_IGNORE_SIZE
		sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		sprite.scale        = SPRITE_SCALE
		sprite.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sprite.size_flags_vertical   = Control.SIZE_EXPAND_FILL
		col.add_child(sprite)
		_hero_sprites.append(sprite)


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


# ── Popup statystyk ─────────────────────────────────────────────────────────

func _create_stat_popup() -> void:
	_stat_popup = Control.new()
	_stat_popup.custom_minimum_size = Vector2(POPUP_W, POPUP_H)

	_stat_popup.anchor_left   = 0.5
	_stat_popup.anchor_right  = 0.5
	_stat_popup.anchor_top    = 0.5
	_stat_popup.anchor_bottom = 0.5
	_stat_popup.offset_left   = -POPUP_W / 2.0
	_stat_popup.offset_right  =  POPUP_W / 2.0
	_stat_popup.offset_top    = -POPUP_H / 2.0 + POPUP_SHIFT_Y
	_stat_popup.offset_bottom =  POPUP_H / 2.0 + POPUP_SHIFT_Y

	_stat_popup.modulate.a = 0.0
	add_child(_stat_popup)

	# Tło: popup_stats.png lekko przezroczysty
	var bg := TextureRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.texture      = load("res://assets/ui/popup_stats.png")
	bg.expand_mode  = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.modulate.a   = 0.92
	_stat_popup.add_child(bg)

	# Wartości statystyk — nakładka wyrównana do prawej krawędzi każdego wiersza
	_popup_val_labels.clear()
	for i in range(STAT_KEYS.size()):
		var val_lbl := Label.new()
		val_lbl.text = "-"
		val_lbl.add_theme_color_override("font_color", STAT_COLORS[i])
		val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		val_lbl.vertical_alignment   = VERTICAL_ALIGNMENT_CENTER
		val_lbl.clip_text            = true
		val_lbl.anchor_left   = 0.0
		val_lbl.anchor_right  = 1.0
		val_lbl.anchor_top    = 0.0
		val_lbl.anchor_bottom = 0.0
		val_lbl.offset_left   = 10.0
		val_lbl.offset_top    = STAT_Y[i]
		val_lbl.offset_bottom = STAT_Y[i] + STAT_ROW
		val_lbl.offset_right  = -RIGHT_PAD
		_apply_font(val_lbl, SIZE_POPUP_STAT)
		_stat_popup.add_child(val_lbl)
		_popup_val_labels.append(val_lbl)


func _update_popup(hero_index: int) -> void:
	if _stat_popup == null:
		return

	# Pozycja względem centrum ekranu (anchor 0.5 = x:640, y:360)
	match hero_index:
		1:  # Mag — po prawej stronie postaci
			_stat_popup.offset_left  =  170.0
			_stat_popup.offset_right =  170.0 + POPUP_W
		_:  # Wojownik, Rogue — wyśrodkowany
			_stat_popup.offset_left  = -POPUP_W / 2.0
			_stat_popup.offset_right =  POPUP_W / 2.0

	var stats := HERO_STATS[hero_index]
	for i in range(STAT_KEYS.size()):
		_popup_val_labels[i].text = _format_stat_value(str(stats[STAT_KEYS[i]]))

	if _popup_tween:
		_popup_tween.kill()
	_popup_tween = create_tween()
	# Krótki "pop": fade do 0.6, potem do pełnej nieprzezroczystości
	_popup_tween.tween_property(_stat_popup, "modulate:a", 0.6, 0.06)
	_popup_tween.tween_property(_stat_popup, "modulate:a", 1.0, 0.18) \
		.set_ease(Tween.EASE_OUT)


# ── Wejście ─────────────────────────────────────────────────────────────────

func _input(event: InputEvent) -> void:
	if not event is InputEventKey:
		return
	if not event.pressed or event.echo:
		return

	match event.keycode:
		KEY_LEFT, KEY_A:
			_navigate(-1)
		KEY_RIGHT, KEY_D:
			_navigate(1)
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			_confirm()
		KEY_ESCAPE:
			_go_to_menu()


func _navigate(direction: int) -> void:
	_current_index = (_current_index + direction + HEROES.size()) % HEROES.size()
	_update_selection()


func _update_selection() -> void:
	if _scale_tween:
		_scale_tween.kill()
	_scale_tween = create_tween().set_parallel(true)

	for i in range(HEROES.size()):
		var label  := _hero_labels[i]
		var sprite := _hero_sprites[i]
		label.pivot_offset = label.size / 2.0

		if i == _current_index:
			label.add_theme_color_override("font_color", SELECTED_COLOR)
			label.text = "> " + HEROES[i] + " <"
			_scale_tween.tween_property(label,  "scale",    Vector2(1.08, 1.08), 0.14) \
				.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
			sprite.pivot_offset = sprite.size / 2.0
			_scale_tween.tween_property(sprite, "scale",    SPRITE_SCALE_SEL,   0.14) \
				.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
			_scale_tween.tween_property(sprite, "modulate", GOLD_MODULATE,      0.18) \
				.set_ease(Tween.EASE_OUT)
		else:
			label.add_theme_color_override("font_color", NORMAL_COLOR)
			label.text = HEROES[i]
			_scale_tween.tween_property(label,  "scale",    Vector2(1.0, 1.0),  0.10) \
				.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
			sprite.pivot_offset = sprite.size / 2.0
			_scale_tween.tween_property(sprite, "scale",    SPRITE_SCALE,       0.10) \
				.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
			_scale_tween.tween_property(sprite, "modulate", DIM_MODULATE,       0.18) \
				.set_ease(Tween.EASE_OUT)

	_update_popup(_current_index)


func _confirm() -> void:
	var gs := get_node_or_null("/root/GameState")
	if gs:
		gs.selected_hero_index = _current_index
	print("[HeroSelection] Wybrano: %s" % HEROES[_current_index])
	_go_to_menu()


func _go_to_menu() -> void:
	get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")
