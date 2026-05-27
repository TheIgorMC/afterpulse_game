## MiniMap — radar circolare in alto a destra con sweep rotante e fog of war.
## Scopre le risorse (nodi nel gruppo "resource") man mano che lo sweep le attraversa.
## Fog of war: celle rivelate solo quando il drone ci passa vicino.
class_name MiniMap
extends CanvasLayer

# ── LAYOUT ────────────────────────────────────────────────────────────────────
const MAP_RADIUS:  float   = 88.0           # raggio pixel del cerchio radar
const BORDER_W:    float   = 2.5
const WORLD_RANGE: float   = 22.0           # unità mondo dal centro al bordo
## Distanza in pixel dal bordo top-right dello schermo.
const MARGIN:      Vector2 = Vector2(18.0, 18.0)

# ── COLORI (tema cyberpunk) ────────────────────────────────────────────────────
const COL_BG:       Color = Color(0.02, 0.05, 0.12, 0.90)
const COL_BORDER:   Color = Color(0.0,  0.83, 1.0,  0.88)
const COL_RING:     Color = Color(0.0,  0.83, 1.0,  0.07)
const COL_GRID:     Color = Color(0.0,  0.83, 1.0,  0.05)
const COL_SWEEP:    Color = Color(0.0,  1.0,  0.55, 0.60)
const COL_GLOW:     Color = Color(0.0,  0.85, 0.45, 0.10)
const COL_DRONE:    Color = Color(0.0,  0.83, 1.0,  1.0)
const COL_RESOURCE: Color = Color(1.0,  0.82, 0.0,  0.95)
const COL_OBSTACLE: Color = Color(0.15, 0.25, 0.45, 0.40)
const COL_WALL:     Color = Color(0.20, 0.35, 0.55, 0.55)
const COL_FOG:      Color = Color(0.01, 0.03, 0.07, 0.80)
const COL_LABEL:    Color = Color(0.0,  0.83, 1.0,  0.55)

# ── RADAR ─────────────────────────────────────────────────────────────────────
const SWEEP_RPS:   float = 0.55              # rotazioni al secondo
const REVEAL_DIST: float = 15.0             # unità mondo: distanza sweep→risorsa per rivelarla
const GLOW_ARC:    float = TAU / 5.5        # ampiezza trail dietro lo sweep (rad)
const SWEEP_WIN:   float = 0.13             # finestra angolare (rad ~7.5°) per il reveal

# ── FOG OF WAR ────────────────────────────────────────────────────────────────
const FOG_CELL:    float = 2.0              # dimensione cella (unità mondo)
const EXPLORE_R:   float = 3.5             # raggio rivelazione fog attorno al drone

# ── STATO ─────────────────────────────────────────────────────────────────────
var _drone:     CharacterBody3D = null
var _sweep_angle: float         = -PI / 2.0   # parte da ore 12
var _resources: Array           = []           # Node3D con gruppo "resource"

# instance_id → bool  (risorsa scoperta dallo sweep)
var _res_revealed: Dictionary = {}
# instance_id → float (0..1, alpha del blip — fade-in dopo reveal)
var _res_alpha:    Dictionary = {}

# Vector2i(world_x/FOG_CELL, world_z/FOG_CELL) → float 0..1 (1 = rivelata)
var _fog: Dictionary = {}

var _ctrl: Control   # figlio che gestisce il disegno (hook draw signal)


# ── INIT ──────────────────────────────────────────────────────────────────────

func _ready() -> void:
	layer = 20
	_ctrl = Control.new()
	_ctrl.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_ctrl)
	_ctrl.draw.connect(_on_draw)
	call_deferred("_late_init")


func _late_init() -> void:
	var nodes: Array = get_tree().get_nodes_in_group("player_drone")
	if nodes.size() > 0:
		_drone = nodes[0] as CharacterBody3D
	_resources = get_tree().get_nodes_in_group("resource")
	for r in _resources:
		var id: int = r.get_instance_id()
		_res_revealed[id] = false
		_res_alpha[id]    = 0.0


# ── UPDATE ────────────────────────────────────────────────────────────────────

func _process(delta: float) -> void:
	if _drone == null:
		_late_init()
		return

	# Avanza sweep
	_sweep_angle = fmod(_sweep_angle + SWEEP_RPS * TAU * delta, TAU)

	# Fog reveal attorno al drone
	_reveal_fog_around(_drone.global_position)

	# Controlla quali risorse vengono attraversate dallo sweep
	for r in _resources:
		var id: int = r.get_instance_id()
		if _res_revealed.get(id, false):
			_res_alpha[id] = minf(_res_alpha[id] + delta * 3.0, 1.0)
			continue
		var world_pos: Vector3 = (r as Node3D).global_position
		var rel: Vector2 = Vector2(
			world_pos.x - _drone.global_position.x,
			world_pos.z - _drone.global_position.z
		)
		if rel.length() > REVEAL_DIST:
			continue
		# Angolo della risorsa nel sistema di coordinate della minimappa
		# World +X → minimap +X (right), World +Z → minimap +Y (down)
		# Angolo da "nord" (minimap up = world -Z): atan2(rel.x, -rel.y)
		var res_angle: float = atan2(rel.x, -rel.y)
		var diff: float = angle_difference(_sweep_angle, res_angle)
		if absf(diff) < SWEEP_WIN:
			_res_revealed[id] = true
			_res_alpha[id]    = 0.0   # fade-in

	_ctrl.queue_redraw()


func _reveal_fog_around(pos: Vector3) -> void:
	var cx: int    = roundi(pos.x / FOG_CELL)
	var cz: int    = roundi(pos.z / FOG_CELL)
	var cell_r: int = ceili(EXPLORE_R / FOG_CELL)
	for dx in range(-cell_r, cell_r + 1):
		for dz in range(-cell_r, cell_r + 1):
			var wx: float = (cx + dx) * FOG_CELL
			var wz: float = (cz + dz) * FOG_CELL
			if Vector2(wx - pos.x, wz - pos.z).length() <= EXPLORE_R:
				_fog[Vector2i(cx + dx, cz + dz)] = 1.0


# ── DISEGNO ───────────────────────────────────────────────────────────────────

func _on_draw() -> void:
	if _drone == null:
		return
	var vp:    Vector2 = _ctrl.get_viewport_rect().size
	var center: Vector2 = Vector2(
		vp.x - MARGIN.x - MAP_RADIUS,
		MARGIN.y  + MAP_RADIUS
	)
	_draw_bg(center)
	_draw_fog(center)
	_draw_grid(center)
	_draw_walls(center)
	_draw_sweep(center)
	_draw_resources(center)
	_draw_drone(center)
	_draw_border(center)
	_draw_label(center)


## Converte posizione mondo 3D → pixel minimappa (relativa al drone = centro).
func _w2m(world_pos: Vector3, center: Vector2) -> Vector2:
	var rel: Vector2 = Vector2(
		world_pos.x - _drone.global_position.x,
		world_pos.z - _drone.global_position.z
	)
	return center + rel * (MAP_RADIUS / WORLD_RANGE)


func _draw_bg(c: Vector2) -> void:
	_ctrl.draw_circle(c, MAP_RADIUS, COL_BG)
	var ch: Color = Color(COL_RING.r, COL_RING.g, COL_RING.b, 0.09)
	_ctrl.draw_line(c + Vector2(-MAP_RADIUS, 0.0), c + Vector2(MAP_RADIUS, 0.0), ch, 1.0)
	_ctrl.draw_line(c + Vector2(0.0, -MAP_RADIUS), c + Vector2(0.0, MAP_RADIUS), ch, 1.0)
	_ctrl.draw_arc(c, MAP_RADIUS * 0.33, 0.0, TAU, 48, COL_RING, 1.0)
	_ctrl.draw_arc(c, MAP_RADIUS * 0.66, 0.0, TAU, 64, COL_RING, 1.0)


func _draw_fog(c: Vector2) -> void:
	var cell_px: float  = FOG_CELL * MAP_RADIUS / WORLD_RANGE
	var half: int       = ceili(WORLD_RANGE / FOG_CELL) + 1
	var drone_pos: Vector3 = _drone.global_position
	var cx0: int = roundi(drone_pos.x / FOG_CELL)
	var cz0: int = roundi(drone_pos.z / FOG_CELL)

	for dx in range(-half, half + 1):
		for dz in range(-half, half + 1):
			var key := Vector2i(cx0 + dx, cz0 + dz)
			var revealed: float = _fog.get(key, 0.0)
			if revealed >= 1.0:
				continue
			var wx: float = key.x * FOG_CELL
			var wz: float = key.y * FOG_CELL
			var rel: Vector2 = Vector2(wx - drone_pos.x, wz - drone_pos.z)
			var px: Vector2  = c + rel * (MAP_RADIUS / WORLD_RANGE)
			if (px - c).length() > MAP_RADIUS + cell_px:
				continue
			var a: float = COL_FOG.a * (1.0 - revealed)
			_ctrl.draw_rect(
				Rect2(px - Vector2(cell_px * 0.5, cell_px * 0.5), Vector2(cell_px, cell_px)),
				Color(COL_FOG.r, COL_FOG.g, COL_FOG.b, a)
			)


func _draw_grid(c: Vector2) -> void:
	var step_w:  float = 4.0
	var step_px: float = step_w * MAP_RADIUS / WORLD_RANGE
	var n: int = ceili(MAP_RADIUS / step_px) + 1
	for i in range(-n, n + 1):
		var off: float = i * step_px
		if absf(off) >= MAP_RADIUS:
			continue
		var half_len: float = sqrt(MAP_RADIUS * MAP_RADIUS - off * off)
		_ctrl.draw_line(c + Vector2(-half_len, off), c + Vector2(half_len, off), COL_GRID, 1.0)
		_ctrl.draw_line(c + Vector2(off, -half_len), c + Vector2(off, half_len), COL_GRID, 1.0)


func _draw_walls(c: Vector2) -> void:
	var we: float = 20.0
	var corners: Array[Vector3] = [
		Vector3(-we, 0.0, -we), Vector3( we, 0.0, -we),
		Vector3( we, 0.0,  we), Vector3(-we, 0.0,  we),
	]
	for i in range(4):
		var a: Vector2 = _w2m(corners[i], c)
		var b: Vector2 = _w2m(corners[(i + 1) % 4], c)
		_ctrl.draw_line(a, b, COL_WALL, 1.5)


func _draw_sweep(c: Vector2) -> void:
	# Trail glow a ventaglio dietro lo sweep
	const STEPS: int = 30
	for i in range(STEPS):
		var t:     float = float(i) / float(STEPS)
		var a:     float = _sweep_angle - GLOW_ARC * t
		var alpha: float = COL_GLOW.a * (1.0 - t) * (1.0 - t)
		var end:   Vector2 = c + Vector2(cos(a), sin(a)) * MAP_RADIUS
		_ctrl.draw_line(c, end, Color(COL_GLOW.r, COL_GLOW.g, COL_GLOW.b, alpha), 3.5)
	# Linea sweep principale
	var sweep_end: Vector2 = c + Vector2(cos(_sweep_angle), sin(_sweep_angle)) * MAP_RADIUS
	_ctrl.draw_line(c, sweep_end, COL_SWEEP, 1.5)
	# Punto centrale luminoso
	_ctrl.draw_circle(c, 2.5, COL_SWEEP)


func _draw_resources(c: Vector2) -> void:
	for r in _resources:
		var id:    int   = r.get_instance_id()
		var alpha: float = _res_alpha.get(id, 0.0)
		if alpha <= 0.01:
			continue
		var px: Vector2 = _w2m((r as Node3D).global_position, c)
		if (px - c).length() > MAP_RADIUS - 5.0:
			continue
		var col: Color = Color(COL_RESOURCE.r, COL_RESOURCE.g, COL_RESOURCE.b, alpha)
		# Blip: rombo
		var s: float = 4.0
		var pts: PackedVector2Array = PackedVector2Array([
			px + Vector2(0.0, -s),
			px + Vector2(s,    0.0),
			px + Vector2(0.0,  s),
			px + Vector2(-s,   0.0),
		])
		_ctrl.draw_colored_polygon(pts, col)
		# Punto centrale
		_ctrl.draw_circle(px, 1.5, Color(1.0, 1.0, 0.9, alpha))


func _draw_drone(c: Vector2) -> void:
	# Freccia nella direzione di movimento
	var vel: Vector2 = Vector2(_drone.velocity.x, _drone.velocity.z)
	var dir: Vector2
	if vel.length() > 0.2:
		dir = vel.normalized()
	else:
		# Usa la direzione del visual del drone se fermo
		var visual: Node3D = _drone.get_node_or_null("DroneVisual")
		if visual:
			var ry: float = visual.rotation.y
			dir = Vector2(-sin(ry), cos(ry))  # -Z locale → schermo
		else:
			dir = Vector2(0.0, -1.0)

	# Triangolino orientato
	var perp: Vector2 = Vector2(-dir.y, dir.x)
	var tip:  Vector2 = c + dir  * 7.0
	var bl:   Vector2 = c - dir  * 4.0 + perp * 4.5
	var br:   Vector2 = c - dir  * 4.0 - perp * 4.5
	var pts: PackedVector2Array = PackedVector2Array([tip, bl, br])
	_ctrl.draw_colored_polygon(pts, COL_DRONE)
	_ctrl.draw_circle(c, 2.5, COL_DRONE)


func _draw_border(c: Vector2) -> void:
	_ctrl.draw_arc(c, MAP_RADIUS,       0.0, TAU, 96, COL_BORDER, BORDER_W)
	_ctrl.draw_arc(c, MAP_RADIUS - 4.0, 0.0, TAU, 96,
		Color(COL_BORDER.r, COL_BORDER.g, COL_BORDER.b, 0.28), 1.0)


func _draw_label(c: Vector2) -> void:
	var font:      Font = ThemeDB.fallback_font
	var font_size: int  = 10
	var text:      String = "RADAR"
	var tw: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	_ctrl.draw_string(font,
		Vector2(c.x - tw * 0.5, c.y - MAP_RADIUS - 5.0),
		text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, COL_LABEL)
