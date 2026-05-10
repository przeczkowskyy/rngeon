extends CanvasLayer

const SELECTED_COLOR := Color(1.0, 0.84, 0.0, 1.0)
const GOLD_BORDER    := Color(1.0, 0.84, 0.0, 1.0)

const UI_GOLD_LABEL   := Color("#D6B35A")
const UI_GOLD_VALUE   := Color("#E6C76A")
const UI_HP_VALUE     := Color("#C84A3A")
const UI_MANA_VALUE   := Color("#5B8FCC")
const UI_TEXT_NEUTRAL := Color("#B8B8B8")
const UI_XP           := Color("#CFAE5B")
const UI_OUTLINE      := Color("#000000")
const UI_OUTLINE_SIZE := 1

const SIZE_HUD_NAME  := 9
const SIZE_HUD_STAT  := 9
const SIZE_POPUP_STAT := 10

const STAT_KEYS: Array[String] = [
	"Zdrowie", "Obrazenia", "Pancerz", "Magia", "Mana", "Unik", "Kryt. Szansa"
]

const STAT_COLORS: Array[Color] = [
	Color(0.537, 0.259, 0.18, 1.0),  # Zdrowie      — HP
	Color(0.628, 0.439, 0.196, 1.0),  # Obrazenia    — DAMAGE
	Color(0.42, 0.41, 0.37, 1.0),  # Pancerz      — ARMOR
	Color(0.48, 0.30, 0.62, 1.0),  # Magia        — MAGIC
	Color(0.228, 0.306, 0.449, 1.0),  # Mana         — MANA
	Color(0.281, 0.357, 0.085, 1.0),  # Unik         — DODGE
	Color(0.561, 0.424, 0.194, 1.0),  # Kryt. Szansa — CRIT
]

const POPUP_W   := 255.0
const POPUP_H   := 336.0
const STAT_ROW  := 29.0
const RIGHT_PAD := 50.0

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

var _font:             Font           = null
var _root:             Control        = null
var _hud_name_label:   Label          = null
var _hud_hp_label:     Label          = null
var _hud_gold_label:   Label          = null
var _thumb_tex:        TextureRect    = null
var _hud_mana_label:   Label          = null
var _stat_popup:       Control        = null
var _popup_val_labels: Array[Label]   = []
var _popup_tween:      Tween          = null


func _ready() -> void:
	layer   = 10
	visible = false
	_font = _load_pixel_font()
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_build_hud()
	_build_popup()


func show_hud() -> void:
	_refresh_hero_data()
	visible = true


func hide_hud() -> void:
	visible = false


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


func _apply_outline(label: Label) -> void:
	label.add_theme_color_override("font_outline_color", UI_OUTLINE)
	label.add_theme_constant_override("outline_size", UI_OUTLINE_SIZE)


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


# ── HUD panel ────────────────────────────────────────────────────────────────

func _build_hud() -> void:
	var hud := Control.new()
	hud.mouse_filter  = Control.MOUSE_FILTER_STOP
	hud.anchor_left   = 0.0
	hud.anchor_right  = 0.0
	hud.anchor_top    = 1.0
	hud.anchor_bottom = 1.0
	hud.offset_left   =  7.0
	hud.offset_right  = 245.0
	hud.offset_top    = -195.0
	hud.offset_bottom = -37.0
	_root.add_child(hud)

	var bg := TextureRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.texture      = load("res://assets/ui/gui.png")
	bg.expand_mode  = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(bg)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left",   24)
	margin.add_theme_constant_override("margin_right",  24)
	margin.add_theme_constant_override("margin_top",    39)
	margin.add_theme_constant_override("margin_bottom", 20)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 5)
	margin.add_child(vbox)

	_hud_name_label = Label.new()
	_hud_name_label.text = "Wojownik"
	_hud_name_label.add_theme_color_override("font_color", UI_GOLD_LABEL)
	_hud_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_apply_font(_hud_name_label, SIZE_HUD_NAME)
	_apply_outline(_hud_name_label)
	vbox.add_child(_hud_name_label)

	var name_spacer := Control.new()
	name_spacer.custom_minimum_size = Vector2(0.0, 1.0)
	name_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(name_spacer)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	vbox.add_child(row)

	var thumb_spacer := Control.new()
	thumb_spacer.custom_minimum_size = Vector2(5.0, 0.0)
	thumb_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(thumb_spacer)

	var thumb := Control.new()
	thumb.custom_minimum_size = Vector2(45.0, 45.0)
	thumb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(thumb)

	var thumb_bg := ColorRect.new()
	thumb_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	thumb_bg.color = Color(0.0, 0.0, 0.0, 0.55)
	thumb_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	thumb.add_child(thumb_bg)

	_thumb_tex = TextureRect.new()
	_thumb_tex.set_anchors_preset(Control.PRESET_FULL_RECT)
	_thumb_tex.expand_mode  = TextureRect.EXPAND_IGNORE_SIZE
	_thumb_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_thumb_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_thumb_tex.visible = false
	thumb.add_child(_thumb_tex)

	var stat_vbox := VBoxContainer.new()
	stat_vbox.add_theme_constant_override("separation", 5)
	stat_vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_child(stat_vbox)

	_hud_hp_label = Label.new()
	_hud_hp_label.text = "HP:    23/23"
	_hud_hp_label.add_theme_color_override("font_color", UI_HP_VALUE)
	_apply_font(_hud_hp_label, SIZE_HUD_STAT)
	_apply_outline(_hud_hp_label)
	stat_vbox.add_child(_hud_hp_label)

	var mana_spacer := Control.new()
	mana_spacer.custom_minimum_size = Vector2(0.0, 2.0)
	mana_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stat_vbox.add_child(mana_spacer)

	_hud_mana_label = Label.new()
	_hud_mana_label.text = "MP:    0/0"
	_hud_mana_label.add_theme_color_override("font_color", UI_MANA_VALUE)
	_apply_font(_hud_mana_label, SIZE_HUD_STAT)
	_apply_outline(_hud_mana_label)
	stat_vbox.add_child(_hud_mana_label)

	var gold_spacer := Control.new()
	gold_spacer.custom_minimum_size = Vector2(0.0, 2.0)
	gold_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stat_vbox.add_child(gold_spacer)

	_hud_gold_label = Label.new()
	_hud_gold_label.text = "Złoto: 0"
	_hud_gold_label.add_theme_color_override("font_color", UI_GOLD_LABEL)
	_apply_font(_hud_gold_label, SIZE_HUD_STAT)
	_apply_outline(_hud_gold_label)
	stat_vbox.add_child(_hud_gold_label)

	var lvl_spacer := Control.new()
	lvl_spacer.custom_minimum_size = Vector2(0.0, 0.0)
	lvl_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(lvl_spacer)

	var lvl_lbl := Label.new()
	lvl_lbl.text = "LVL 1  |  0 / 100 XP"
	lvl_lbl.add_theme_color_override("font_color", UI_XP)
	lvl_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_apply_font(lvl_lbl, 8)
	_apply_outline(lvl_lbl)
	vbox.add_child(lvl_lbl)

	hud.mouse_entered.connect(_on_hud_hover_enter)
	hud.mouse_exited.connect(_on_hud_hover_exit)


# ── Stat popup ───────────────────────────────────────────────────────────────

func _build_popup() -> void:
	_stat_popup = Control.new()
	_stat_popup.custom_minimum_size = Vector2(POPUP_W, POPUP_H)
	_stat_popup.anchor_left   = 0.0
	_stat_popup.anchor_right  = 0.0
	_stat_popup.anchor_top    = 1.0
	_stat_popup.anchor_bottom = 1.0
	_stat_popup.offset_left   =  230.0
	_stat_popup.offset_right  =  230.0 + POPUP_W
	_stat_popup.offset_top    = -(42.0 + POPUP_H)
	_stat_popup.offset_bottom = -42.0
	_stat_popup.modulate.a    = 0.0
	_stat_popup.mouse_filter  = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_stat_popup)

	var bg := TextureRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.texture      = load("res://assets/ui/popup_stats.png")
	bg.expand_mode  = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.modulate.a   = 0.92
	_stat_popup.add_child(bg)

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


func _refresh_hero_data() -> void:
	var gs := get_node_or_null("/root/GameState")
	if gs == null:
		return
	var hero_name: String     = gs.get_hero_name()
	var stats:     Dictionary = gs.get_hero_stats()
	_hud_name_label.text  = hero_name
	var hp_fmt := _format_stat_value(stats["Zdrowie"])
	_hud_hp_label.text    = "HP:    %s/%s" % [hp_fmt, hp_fmt]
	var mp_fmt := _format_stat_value(stats["Mana"])
	_hud_mana_label.text  = "MP:    %s/%s" % [mp_fmt, mp_fmt]
	for i in range(STAT_KEYS.size()):
		_popup_val_labels[i].text = _format_stat_value(str(stats[STAT_KEYS[i]]))
	match gs.selected_hero_index:
		0:
			_thumb_tex.texture = load("res://assets/characters/warrior_miniaturka.png")
			_thumb_tex.visible = true
		1:
			_thumb_tex.texture = load("res://assets/characters/mag_miniaturka.png")
			_thumb_tex.visible = true
		2:
			_thumb_tex.texture = load("res://assets/characters/rogue_miniaturka.png")
			_thumb_tex.visible = true
		_:
			_thumb_tex.visible = false


func _on_hud_hover_enter() -> void:
	if _popup_tween:
		_popup_tween.kill()
	_popup_tween = create_tween()
	_popup_tween.tween_property(_stat_popup, "modulate:a", 1.0, 0.18).set_ease(Tween.EASE_OUT)


func _on_hud_hover_exit() -> void:
	if _popup_tween:
		_popup_tween.kill()
	_popup_tween = create_tween()
	_popup_tween.tween_property(_stat_popup, "modulate:a", 0.0, 0.14).set_ease(Tween.EASE_IN)
