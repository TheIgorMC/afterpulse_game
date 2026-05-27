## PauseMenu — CanvasLayer con pannello di pausa. ESC per aprire/chiudere.
## Mette in pausa l'intero albero di scena tramite get_tree().paused.
## Il nodo stesso deve avere process_mode = ALWAYS per rispondere durante la pausa.
class_name PauseMenu
extends CanvasLayer

# ── NODI (creati proceduralmente in _ready) ────────────────────────────────────
var _panel: Panel
var _resume_btn: Button
var _quit_btn: Button

var _is_paused: bool = false

# Stile colori (coerente con il tema cyberpunk di Afterpulse)
const BG_COLOR:      Color = Color(0.02, 0.05, 0.12, 0.88)
const BORDER_COLOR:  Color = Color(0.0,  0.83, 1.0,  0.6)
const TEXT_COLOR:    Color = Color(0.78, 0.85, 0.94, 1.0)
const BTN_NORMAL:    Color = Color(0.04, 0.10, 0.22, 1.0)
const BTN_HOVER:     Color = Color(0.0,  0.35, 0.55, 1.0)
const BTN_PRESS:     Color = Color(0.0,  0.55, 0.75, 1.0)


func _ready() -> void:
	layer = 50
	# Questo nodo deve girare anche quando il gioco è in pausa
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()
	_panel.visible = false


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		_toggle_pause()
		get_viewport().set_input_as_handled()


# ── BUILD UI ──────────────────────────────────────────────────────────────────

func _build_ui() -> void:
	# Sfondo scuro semitrasparente (fullscreen)
	var bg: ColorRect = ColorRect.new()
	bg.color = Color(0.0, 0.0, 0.0, 0.5)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.name = "Background"
	add_child(bg)

	# Pannello centrale
	_panel = Panel.new()
	_panel.custom_minimum_size = Vector2(340.0, 260.0)
	_panel.set_anchors_preset(Control.PRESET_CENTER)
	_panel.offset_left   = -170.0
	_panel.offset_right  = 170.0
	_panel.offset_top    = -130.0
	_panel.offset_bottom = 130.0
	var panel_style: StyleBoxFlat = StyleBoxFlat.new()
	panel_style.bg_color = BG_COLOR
	panel_style.border_color = BORDER_COLOR
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(6)
	_panel.add_theme_stylebox_override("panel", panel_style)
	add_child(_panel)

	# Container verticale dentro il pannello
	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	vbox.add_theme_constant_override("separation", 18)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	_panel.add_child(vbox)

	# Titolo
	var title: Label = Label.new()
	title.text = "— PAUSA —"
	title.add_theme_color_override("font_color", BORDER_COLOR)
	title.add_theme_font_size_override("font_size", 22)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(title)

	var sep: HSeparator = HSeparator.new()
	sep.add_theme_color_override("color", BORDER_COLOR)
	vbox.add_child(sep)

	# Pulsante Resume
	_resume_btn = _make_button("RIPRENDI  [ESC]")
	_resume_btn.pressed.connect(_on_resume)
	vbox.add_child(_resume_btn)

	# Pulsante Quit
	_quit_btn = _make_button("ESCI AL DESKTOP")
	_quit_btn.pressed.connect(_on_quit)
	vbox.add_child(_quit_btn)


func _make_button(label_text: String) -> Button:
	var btn: Button = Button.new()
	btn.text = label_text
	btn.custom_minimum_size = Vector2(240.0, 44.0)
	btn.process_mode = Node.PROCESS_MODE_ALWAYS

	var normal: StyleBoxFlat = StyleBoxFlat.new()
	normal.bg_color = BTN_NORMAL
	normal.border_color = BORDER_COLOR
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(4)

	var hover: StyleBoxFlat = normal.duplicate()
	hover.bg_color = BTN_HOVER

	var pressed_style: StyleBoxFlat = normal.duplicate()
	pressed_style.bg_color = BTN_PRESS

	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover",  hover)
	btn.add_theme_stylebox_override("pressed", pressed_style)
	btn.add_theme_color_override("font_color", TEXT_COLOR)
	btn.add_theme_font_size_override("font_size", 14)
	return btn


# ── LOGICA PAUSA ──────────────────────────────────────────────────────────────

func _toggle_pause() -> void:
	_is_paused = not _is_paused
	_panel.visible = _is_paused
	get_node("Background").visible = _is_paused
	get_tree().paused = _is_paused


func _on_resume() -> void:
	_toggle_pause()


func _on_quit() -> void:
	get_tree().paused = false
	get_tree().quit()
