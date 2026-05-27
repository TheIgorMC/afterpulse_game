## AmmoHUD — display munizioni in basso a destra.
## Mostra i rounds nel caricatore come punti luminosi, la riserva come numero,
## e un indicatore di ricarica animato.
class_name AmmoHUD
extends CanvasLayer

# ── LAYOUT ────────────────────────────────────────────────────────────────────
const MARGIN:      Vector2 = Vector2(18.0, 18.0)   # dal bordo bottom-right
const DOT_SIZE:    float   = 7.0
const DOT_GAP:     float   = 4.0
const DOT_COLS:    int     = 6     # quante colonne di proiettili per riga

# ── COLORI ────────────────────────────────────────────────────────────────────
const COL_DOT_FULL:  Color = Color(0.0,  0.83, 1.0,  1.0)    # cyan carico
const COL_DOT_EMPTY: Color = Color(0.0,  0.83, 1.0,  0.18)   # vuoto opaco
const COL_DOT_GLOW:  Color = Color(0.0,  0.83, 1.0,  0.25)   # alone
const COL_RESERVE:   Color = Color(0.55, 0.75, 0.90, 0.85)
const COL_LABEL:     Color = Color(0.0,  0.83, 1.0,  0.50)
const COL_RELOAD:    Color = Color(1.0,  0.65, 0.05, 1.0)    # arancione RICARICA

# ── STATO ─────────────────────────────────────────────────────────────────────
var _drone:         DroneController = null
var _ctrl:          Control
var _reload_flash:  float           = 0.0   # timer per il lampeggio RICARICA
var _pulse_time:    float           = 0.0


func _ready() -> void:
	layer = 15
	_ctrl = Control.new()
	_ctrl.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_ctrl)
	_ctrl.draw.connect(_on_draw)
	EventBus.ammo_changed.connect(_on_ammo_changed)
	call_deferred("_late_init")


func _late_init() -> void:
	var nodes: Array = get_tree().get_nodes_in_group("player_drone")
	if nodes.size() > 0:
		_drone = nodes[0] as DroneController


func _process(delta: float) -> void:
	if _drone == null:
		_late_init()
		return
	_pulse_time  += delta * 3.5
	_reload_flash = maxf(0.0, _reload_flash - delta)
	_ctrl.queue_redraw()


# ── DISEGNO ───────────────────────────────────────────────────────────────────

func _on_draw() -> void:
	if _drone == null:
		return
	var vp:    Vector2 = _ctrl.get_viewport_rect().size
	var stats: DroneStats = _drone.stats

	# Dimensioni blocco caricatore
	var rows:        int   = ceili(float(stats.magazine_size) / float(DOT_COLS))
	var block_w:     float = DOT_COLS * (DOT_SIZE + DOT_GAP) - DOT_GAP
	var block_h:     float = rows    * (DOT_SIZE + DOT_GAP) - DOT_GAP
	# Riserva testo
	var font:        Font  = ThemeDB.fallback_font
	var reserve_fs:  int   = 12
	var label_fs:    int   = 9
	var total_h:     float = block_h + 6.0 + reserve_fs + 4.0 + label_fs

	# Angolo bottom-right
	var origin: Vector2 = Vector2(
		vp.x - MARGIN.x - block_w,
		vp.y - MARGIN.y - total_h
	)

	# ── Etichetta "CARICATORE" ─────────────────────────────────────────────────
	_ctrl.draw_string(font, origin - Vector2(0.0, 4.0),
		"CARICATORE", HORIZONTAL_ALIGNMENT_LEFT, -1, label_fs, COL_LABEL)

	# ── Punti rounds ──────────────────────────────────────────────────────────
	for i in range(stats.magazine_size):
		var col:   int    = i % DOT_COLS
		var row:   int    = i / DOT_COLS
		var px:    Vector2 = origin + Vector2(
			col * (DOT_SIZE + DOT_GAP),
			row * (DOT_SIZE + DOT_GAP)
		)
		var is_loaded: bool = i < stats.magazine_current

		if is_loaded:
			# Alone glow
			_ctrl.draw_rect(
				Rect2(px - Vector2(2, 2), Vector2(DOT_SIZE + 4, DOT_SIZE + 4)),
				COL_DOT_GLOW
			)
			# Pulse leggero sui rounds caricati
			var bright: float = 1.0 + sin(_pulse_time + i * 0.3) * 0.08
			var col_lit: Color = Color(
				COL_DOT_FULL.r * bright,
				COL_DOT_FULL.g * bright,
				COL_DOT_FULL.b * bright,
				COL_DOT_FULL.a
			)
			_ctrl.draw_rect(Rect2(px, Vector2(DOT_SIZE, DOT_SIZE)), col_lit)
		else:
			_ctrl.draw_rect(Rect2(px, Vector2(DOT_SIZE, DOT_SIZE)), COL_DOT_EMPTY)

	# ── Riserva ───────────────────────────────────────────────────────────────
	var reserve_y: float = origin.y + block_h + 6.0
	_ctrl.draw_string(font,
		Vector2(origin.x, reserve_y + reserve_fs),
		"RISERVA  %d / %d" % [stats.ammo_reserve, stats.ammo_reserve_max],
		HORIZONTAL_ALIGNMENT_LEFT, -1, reserve_fs, COL_RESERVE)

	# ── Indicatore RICARICA ────────────────────────────────────────────────────
	if _drone._is_reloading:
		var progress: float = 1.0 - (_drone._reload_timer / _drone.RELOAD_TIME)
		var bar_w:    float = block_w * progress
		var bar_y:    float = reserve_y + reserve_fs + 6.0
		# Barra di progresso
		_ctrl.draw_rect(
			Rect2(origin.x, bar_y, block_w, 3.0),
			Color(COL_RELOAD.r, COL_RELOAD.g, COL_RELOAD.b, 0.25)
		)
		_ctrl.draw_rect(
			Rect2(origin.x, bar_y, bar_w, 3.0),
			COL_RELOAD
		)
		# Testo lampeggiante
		var blink: float = abs(sin(_pulse_time * 2.0))
		_ctrl.draw_string(font,
			Vector2(origin.x, bar_y + 3.0 + label_fs + 2.0),
			"RICARICA...", HORIZONTAL_ALIGNMENT_LEFT, -1, label_fs,
			Color(COL_RELOAD.r, COL_RELOAD.g, COL_RELOAD.b, blink))


func _on_ammo_changed(_ammo_type: String, _amount: int) -> void:
	_ctrl.queue_redraw()
