## DebugOverlay — overlay sviluppo con info real-time. Attivabile con F1.
## Si disabilita automaticamente nelle build di release.
extends CanvasLayer

const ENABLED_IN_RELEASE: bool = false

var _label: RichTextLabel
var _visible_debug: bool = false
var _lines: Dictionary = {}


func _ready() -> void:
	if not OS.is_debug_build() and not ENABLED_IN_RELEASE:
		queue_free()
		return
	layer = 100
	_label = RichTextLabel.new()
	_label.bbcode_enabled = true
	_label.position = Vector2(10, 10)
	_label.size = Vector2(400, 600)
	_label.add_theme_font_size_override("normal_font_size", 13)
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(0, 0, 0, 0.55)
	style.corner_radius_top_left = 4
	style.corner_radius_top_right = 4
	style.corner_radius_bottom_left = 4
	style.corner_radius_bottom_right = 4
	_label.add_theme_stylebox_override("normal", style)
	add_child(_label)
	_label.visible = _visible_debug


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.physical_keycode == KEY_F1 and event.pressed:
		_visible_debug = not _visible_debug
		_label.visible = _visible_debug


func _process(_delta: float) -> void:
	if not _visible_debug:
		return
	var text: String = "[color=#00d4ff][b]AFTERPULSE DEBUG[/b][/color]\n"
	text += "[color=#5a7090]F1 per nascondere[/color]\n\n"
	for key: String in _lines.keys():
		text += "[color=#c8d8f0]%s[/color]: [color=#39ff14]%s[/color]\n" % [key, str(_lines[key])]
	_label.text = text


## Imposta un valore nel debug overlay. Chiama ogni frame per aggiornamenti live.
## Esempio: DebugOverlay.set_value("HP", 80)
func set_value(key: String, value: Variant) -> void:
	_lines[key] = value


## Rimuove una chiave dal debug overlay.
func clear_value(key: String) -> void:
	_lines.erase(key)


## Rimuove tutte le chiavi.
func clear_all() -> void:
	_lines.clear()
