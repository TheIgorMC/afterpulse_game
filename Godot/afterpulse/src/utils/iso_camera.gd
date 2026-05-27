## IsoCamera — Camera3D ortografica isometrica top-down a 45°.
## Segue il drone frame-per-frame senza spring/lerp: posizione = drone + offset ogni frame.
## La rotazione viene calcolata UNA VOLTA da look_at() e poi bloccata → nessun jitter.
## Sibling del drone nella scena (NON figlio — altrimenti ruoterebbe col drone).
class_name IsoCamera
extends Camera3D

# ── PARAMETRI ─────────────────────────────────────────────────────────────────
## Offset dalla posizione del target. X==Z garantisce 45° yaw esatto.
## Aumentare Y per visuale più top-down, diminuire per più "cinematica".
@export var offset: Vector3         = Vector3(7.0, 16.0, 7.0)
## Dimensione ortografica (zoom). Più basso = più zoom in.
@export var ortho_size: float       = 12.0
## Lunghezza del look-ahead nella direzione di movimento.
@export var look_ahead_dist: float  = 1.5
## Velocità aggiornamento look-ahead.
@export var look_ahead_speed: float = 5.0

# ── STATO ─────────────────────────────────────────────────────────────────────
var _target: CharacterBody3D        = null
var _look_ahead: Vector3            = Vector3.ZERO
var _shake_intensity: float         = 0.0
var _shake_duration: float          = 0.0
var _shake_timer: float             = 0.0

## Rotazione calcolata una sola volta dalla geometria dell'offset. Poi immutabile.
var _fixed_rotation: Vector3        = Vector3.ZERO
var _rotation_ready: bool           = false


func _ready() -> void:
	projection = Camera3D.PROJECTION_ORTHOGONAL
	size = ortho_size
	make_current()
	call_deferred("_find_target")


func _find_target() -> void:
	var nodes: Array = get_tree().get_nodes_in_group("player_drone")
	if nodes.size() > 0:
		_target = nodes[0] as CharacterBody3D
		if _target:
			global_position = _target.global_position + offset
			# look_at() UNA VOLTA per calcolare l'angolo geometrico corretto.
			# L'offset (7,16,7) definisce un angolo fisso: ~58° di elevazione, 45° di yaw.
			# Questa rotazione non cambia MAI durante il follow → nessun bounce.
			look_at(_target.global_position, Vector3.UP)
			_fixed_rotation = rotation
			_rotation_ready = true


func _process(delta: float) -> void:
	if _target == null:
		_find_target()
		return

	# Look-ahead
	var vel_xz := Vector3(_target.velocity.x, 0.0, _target.velocity.z)
	var target_ahead := Vector3.ZERO
	if vel_xz.length() > 0.5:
		target_ahead = vel_xz.normalized() * look_ahead_dist
	_look_ahead = _look_ahead.lerp(target_ahead, look_ahead_speed * delta)

	# Posizione desiderata
	var desired := _target.global_position + offset + _look_ahead

	# Shake
	var shake_vec := Vector3.ZERO
	if _shake_timer > 0.0:
		_shake_timer -= delta
		var t := _shake_timer / maxf(_shake_duration, 0.001)
		shake_vec = Vector3(
			randf_range(-1.0, 1.0),
			0.0,
			randf_range(-1.0, 1.0)
		) * _shake_intensity * t

	# Follow DIRETTO — nessuna molla, la camera è vincolata al drone frame-per-frame.
	# Solo il look_ahead ha un lerp leggero, ma la posizione base è istantanea.
	global_position = desired + shake_vec

	# Riapplica la rotazione fissa: isola il movimento dal look angle
	if _rotation_ready:
		rotation = _fixed_rotation


## Scuote la camera per `duration` secondi con `intensity` unità di offset.
func shake(intensity: float, duration: float) -> void:
	_shake_intensity = intensity
	_shake_duration  = duration
	_shake_timer     = duration
