## DroneVisual — rappresentazione 3D placeholder del drone.
## Crea MeshInstance3D proceduralmente in _ready(). Sostituire con AnimatedMesh3D quando arriva l'art.
class_name DroneVisual
extends Node3D

# ── COLORI ────────────────────────────────────────────────────────────────────
const COLOR_NORMAL: Color  = Color(0.0,  0.83, 1.0,  1.0)   # cyan
const COLOR_HURT: Color    = Color(1.0,  1.0,  1.0,  1.0)   # bianco flash
const COLOR_LOW_HP: Color  = Color(1.0,  0.3,  0.15, 1.0)   # rosso
const COLOR_DEAD: Color    = Color(0.25, 0.25, 0.25, 0.7)   # grigio spento
const COLOR_SHIELD: Color  = Color(0.2,  0.5,  1.0,  0.4)   # blu semitrasparente

# ── MESH ──────────────────────────────────────────────────────────────────────
var _body_mesh: MeshInstance3D
var _nose_mesh: MeshInstance3D      # indicatore direzionale
var _shield_mesh: MeshInstance3D    # anello shield

var _body_mat: StandardMaterial3D
var _nose_mat: StandardMaterial3D
var _shield_mat: StandardMaterial3D

# ── STATO ─────────────────────────────────────────────────────────────────────
var _flashing: bool        = false
var _flash_timer: float    = 0.0
const FLASH_DURATION: float = 0.12

var _pulse_time: float     = 0.0
const PULSE_SPEED: float   = 2.2
const PULSE_AMPLITUDE: float = 0.04

var _is_dead: bool         = false
var _shield_visible: bool  = false


func _ready() -> void:
	_build_meshes()
	EventBus.drone_battery_changed.connect(_on_battery_changed)


func _process(delta: float) -> void:
	_pulse_time += delta * PULSE_SPEED

	if _flashing:
		_flash_timer -= delta
		if _flash_timer <= 0.0:
			_flashing = false
			_refresh_color()

	# Pulsazione leggera (effetto "alive")
	if not _is_dead:
		var s: float = 1.0 + sin(_pulse_time) * PULSE_AMPLITUDE
		_body_mesh.scale = Vector3(s, 1.0, s)


# ── BUILD PLACEHOLDER ─────────────────────────────────────────────────────────

func _build_meshes() -> void:
	# Materiale condiviso corpo + naso
	_body_mat = StandardMaterial3D.new()
	_body_mat.albedo_color = COLOR_NORMAL
	_body_mat.emission_enabled = true
	_body_mat.emission = COLOR_NORMAL * 0.25
	_body_mat.roughness = 0.3
	_body_mat.metallic = 0.6

	# Corpo drone — box piatto
	var body_res: BoxMesh = BoxMesh.new()
	body_res.size = Vector3(0.7, 0.22, 0.9)
	_body_mesh = MeshInstance3D.new()
	_body_mesh.mesh = body_res
	_body_mesh.material_override = _body_mat
	add_child(_body_mesh)

	# Naso — cilindro stretto puntato in avanti (-Z)
	_nose_mat = StandardMaterial3D.new()
	_nose_mat.albedo_color = COLOR_NORMAL.lightened(0.3)
	_nose_mat.emission_enabled = true
	_nose_mat.emission = COLOR_NORMAL.lightened(0.3) * 0.4
	var nose_res: CylinderMesh = CylinderMesh.new()
	nose_res.top_radius    = 0.06
	nose_res.bottom_radius = 0.06
	nose_res.height        = 0.38
	_nose_mesh = MeshInstance3D.new()
	_nose_mesh.mesh = nose_res
	_nose_mesh.material_override = _nose_mat
	# Ruota il cilindro di 90° sull'asse X per puntarlo lungo -Z
	_nose_mesh.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	_nose_mesh.position = Vector3(0.0, 0.0, -0.58)
	add_child(_nose_mesh)

	# Shield ring — toro semitrasparente
	_shield_mat = StandardMaterial3D.new()
	_shield_mat.albedo_color = COLOR_SHIELD
	_shield_mat.emission_enabled = true
	_shield_mat.emission = COLOR_SHIELD * 0.6
	_shield_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var shield_res: TorusMesh = TorusMesh.new()
	shield_res.inner_radius = 0.55
	shield_res.outer_radius = 0.72
	_shield_mesh = MeshInstance3D.new()
	_shield_mesh.mesh = shield_res
	_shield_mesh.material_override = _shield_mat
	_shield_mesh.visible = false
	add_child(_shield_mesh)


# ── API PUBBLICA ──────────────────────────────────────────────────────────────

## Orienta il visual verso un punto nel mondo 3D (intersezione mouse / piano Y).
func set_aim_world_pos(world_pos: Vector3) -> void:
	var dir: Vector3 = world_pos - global_position
	dir.y = 0.0
	if dir.length() < 0.1:
		return
	# look_at() fa puntare l'asse -Z locale verso il target.
	# Il naso è posizionato in -Z → la direzione è automaticamente corretta.
	# Proiettiamo il target sullo stesso piano Y per evitare inclinazioni.
	var flat_target := Vector3(global_position.x + dir.x, global_position.y, global_position.z + dir.z)
	look_at(flat_target, Vector3.UP)


## Aggiorna la direzione di movimento (per future animazioni).
func set_move_direction(_dir: Vector3) -> void:
	pass  # placeholder — con sprite animati si userebbe per scegliere l'animazione


## Avvia il flash bianco di danno.
func play_hurt_flash() -> void:
	_flashing = true
	_flash_timer = FLASH_DURATION
	_body_mat.albedo_color = COLOR_HURT
	_body_mat.emission = COLOR_HURT * 0.5


## Avvia animazione morte.
func play_death() -> void:
	_is_dead = true
	_body_mat.albedo_color = COLOR_DEAD
	_body_mat.emission = Color.BLACK
	_nose_mat.albedo_color = COLOR_DEAD
	_nose_mat.emission = Color.BLACK
	_shield_mesh.visible = false


## Mostra/nasconde il ring dello shield.
func set_shield_visible(visible_flag: bool) -> void:
	_shield_visible = visible_flag
	_shield_mesh.visible = visible_flag


func _on_battery_changed(pct: float) -> void:
	if _is_dead or _flashing:
		return
	if pct < 0.25:
		_body_mat.albedo_color = COLOR_LOW_HP
		_body_mat.emission = COLOR_LOW_HP * 0.3
	else:
		_body_mat.albedo_color = COLOR_NORMAL
		_body_mat.emission = COLOR_NORMAL * 0.25


func _refresh_color() -> void:
	var drone: DroneController = get_parent() as DroneController
	if drone and drone.stats:
		if drone.stats.battery_pct() < 0.25:
			_body_mat.albedo_color = COLOR_LOW_HP
			_body_mat.emission = COLOR_LOW_HP * 0.3
		else:
			_body_mat.albedo_color = COLOR_NORMAL
			_body_mat.emission = COLOR_NORMAL * 0.25
	_nose_mat.albedo_color = _body_mat.albedo_color.lightened(0.3)
