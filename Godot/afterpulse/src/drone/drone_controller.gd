## DroneController — CharacterBody3D per movimento isometrico nel piano XZ.
## Il drone si muove con WASD trasformati in coordinate mondo 3D coerenti con la camera a 45°.
class_name DroneController
extends CharacterBody3D

# ── COSTANTI ──────────────────────────────────────────────────────────────────
## Converte la velocità dal JSON (unità pixel 2D) a unità mondo 3D.
## 120 JSON → 120 * 0.04 = 4.8 unità/secondo — calibrare qui se la scena cambia scala.
const SPEED_SCALE: float = 0.04
## Altezza di hover del drone sopra il pavimento (unità mondo).
const HOVER_HEIGHT: float = 0.35
## Accelerazione base (unità/s²). Divisa per inventory_weight_factor.
const BASE_ACCELERATION: float = 14.0
## Decelerazione base (unità/s²). Divisa per inventory_weight_factor.
const BASE_DECELERATION: float = 20.0
## Moltiplicatore velocità in sprint.
const SPRINT_SPEED_MULT: float  = 1.8
## Moltiplicatore drain batteria in sprint.
const SPRINT_DRAIN_MULT: float  = 3.0

# ── NODI FIGLI ────────────────────────────────────────────────────────────────
## Il nodo visuale (DroneVisual) deve chiamarsi "DroneVisual" nella scena.
@onready var visual: Node3D = $DroneVisual

# ── STATS ─────────────────────────────────────────────────────────────────────
var stats: DroneStats = DroneStats.new()

# ── STATO ─────────────────────────────────────────────────────────────────────
enum DroneState { ALIVE, HURT, DEAD }
var state: DroneState = DroneState.ALIVE

const HURT_DURATION: float = 0.25
var _hurt_timer: float = 0.0

var shield_active: bool = false
const SHIELD_BATTERY_DRAIN: float = 2.0
const SHIELD_REGEN_COOLDOWN: float = 3.0
var _shield_regen_cooldown_timer: float = 0.0

## Direzione di movimento corrente nel piano XZ (normalizzata).
var move_direction: Vector3 = Vector3.ZERO

## Peso base dell'inventario loot (1.0 = vuoto). Sprint 3 lo imposta.
var inventory_loot_factor: float = 1.0

var _sprinting: bool = false

# ── ARMA ──────────────────────────────────────────────────────────────────────
## Cadenza di fuoco (rounds/secondo).
const FIRE_RATE:     float = 10.0
## Tempo di ricarica (secondi).
const RELOAD_TIME:   float = 1.5
## Punto di spawn del proiettile: offset davanti al drone (unità mondo).
const MUZZLE_OFFSET: float = 0.75

var _fire_cooldown:  float = 0.0
var _is_reloading:   bool  = false
var _reload_timer:   float = 0.0

## Posizione mondo del mouse proiettata sul piano Y (aggiornata da _process_aim).
var _aim_world_pos: Vector3 = Vector3.ZERO

## Peso totale = loot + munizioni. Usato dall'inerzia movimento.
var inventory_weight_factor: float = 1.0


func _ready() -> void:
	stats.load_from_tier(SaveManager.drone_tier)
	add_to_group("player_drone")
	# Il drone fluttua: disabilita la gravità del CharacterBody3D
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	# Posiziona il drone all'altezza di hover corretta
	global_position.y = HOVER_HEIGHT
	EventBus.drone_damaged.connect(_on_drone_damaged)
	_update_debug()


func _process(delta: float) -> void:
	if state == DroneState.DEAD:
		return
	_process_hurt_timer(delta)
	_process_shield(delta)
	_process_aim()
	_process_weapon(delta)
	_update_weight()
	_update_debug()


func _physics_process(delta: float) -> void:
	if state == DroneState.DEAD:
		return

	# Il drone fluttua: Y è sempre bloccato a HOVER_HEIGHT.
	# Usiamo MOTION_MODE_FLOATING, quindi move_and_slide non applica gravità.
	velocity.y = 0.0
	global_position.y = HOVER_HEIGHT

	_process_movement(delta)
	_process_battery(delta)
	move_and_slide()


# ── MOVIMENTO ─────────────────────────────────────────────────────────────────

func _process_movement(delta: float) -> void:
	# ── Freno di emergenza (Space) ─────────────────────────────────────────────
	if Input.is_action_pressed("brake"):
		velocity.x = move_toward(velocity.x, 0.0, BASE_DECELERATION * 4.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, BASE_DECELERATION * 4.0 * delta)
		move_direction = Vector3.ZERO
		_sprinting = false
		return

	var input_x: float = Input.get_axis("move_left", "move_right")
	var input_y: float = Input.get_axis("move_up", "move_down")

	# Trasformazione isometrica: asse schermo X/Y → piano mondo XZ.
	# Camera a 45° yaw da (+X,+Y,+Z): screen_up = world(-1,0,-1), screen_right = world(+1,0,-1).
	# Matrice: [world_x, world_z] = [[1,1],[-1,1]] * [input_x, input_y]
	var world_x: float = input_x + input_y
	var world_z: float = -input_x + input_y
	var dir3: Vector3 = Vector3(world_x, 0.0, world_z)
	if dir3.length() > 1.0:
		dir3 = dir3.normalized()

	move_direction = dir3

	# ── Sprint (Shift) ─────────────────────────────────────────────────────────
	_sprinting = Input.is_key_pressed(KEY_SHIFT) and dir3.length() > 0.01

	var speed_mult: float = SPRINT_SPEED_MULT if _sprinting else 1.0
	var speed_3d: float   = stats.speed * SPEED_SCALE * speed_mult

	# ── Inerzia: il peso dell'inventario riduce l'accelerazione ───────────────
	var accel: float = BASE_ACCELERATION / maxf(inventory_weight_factor, 0.1)
	var decel: float = BASE_DECELERATION / maxf(inventory_weight_factor, 0.1)

	if dir3.length() > 0.01:
		velocity.x = move_toward(velocity.x, dir3.x * speed_3d, accel * delta)
		velocity.z = move_toward(velocity.z, dir3.z * speed_3d, accel * delta)
		var drain_mult: float = SPRINT_DRAIN_MULT if _sprinting else 1.0
		_drain_battery(stats.battery_drain_per_sec * delta * drain_mult)
		if visual:
			visual.set_move_direction(dir3)
	else:
		velocity.x = move_toward(velocity.x, 0.0, decel * delta)
		velocity.z = move_toward(velocity.z, 0.0, decel * delta)


func _process_battery(delta: float) -> void:
	_drain_battery(0.1 * delta)  # drain passivo minimo


func _drain_battery(amount: float) -> void:
	stats.battery_current = maxf(0.0, stats.battery_current - amount)
	EventBus.drone_battery_changed.emit(stats.battery_pct())
	if stats.is_battery_dead() and state != DroneState.DEAD:
		_die("battery_dead")


# ── AIM ───────────────────────────────────────────────────────────────────────

func _process_aim() -> void:
	# Proietta il mouse sul piano Y=0 e orienta il visual verso quel punto
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return
	var mouse_pos: Vector2 = get_viewport().get_mouse_position()
	var ray_origin: Vector3 = camera.project_ray_origin(mouse_pos)
	var ray_dir: Vector3 = camera.project_ray_normal(mouse_pos)
	# Intersezione con piano Y = global_position.y
	var plane_y: float = global_position.y
	if abs(ray_dir.y) < 0.0001:
		return
	var t: float = (plane_y - ray_origin.y) / ray_dir.y
	var world_mouse: Vector3 = ray_origin + ray_dir * t
	_aim_world_pos = world_mouse
	if visual:
		visual.set_aim_world_pos(world_mouse)


# ── ARMA ──────────────────────────────────────────────────────────────────────

func _process_weapon(delta: float) -> void:
	_fire_cooldown = maxf(0.0, _fire_cooldown - delta)

	# Ricarica in corso
	if _is_reloading:
		_reload_timer -= delta
		if _reload_timer <= 0.0:
			_finish_reload()
		return

	# Sparo (LMB tenuto)
	if Input.is_action_pressed("fire"):
		if stats.magazine_current <= 0:
			# Caricatore vuoto: auto-ricarica se c'è riserva
			if stats.ammo_reserve > 0:
				_start_reload()
		elif _fire_cooldown <= 0.0:
			_fire()

	# Ricarica manuale (R) — solo se caricatore non pieno e riserva disponibile
	if Input.is_action_just_pressed("reload"):
		if stats.magazine_current < stats.magazine_size and stats.ammo_reserve > 0:
			_start_reload()


func _fire() -> void:
	stats.magazine_current -= 1
	_fire_cooldown = 1.0 / FIRE_RATE

	# Direzione di mira
	var aim_dir: Vector3 = (_aim_world_pos - global_position)
	aim_dir.y = 0.0
	if aim_dir.length() < 0.01:
		aim_dir = -global_transform.basis.z   # fallback: avanti del drone
	aim_dir = aim_dir.normalized()

	# Spawn bullet nella scena root
	var bullet: Bullet = Bullet.new()
	get_tree().current_scene.add_child(bullet)
	var spawn_pos: Vector3 = global_position + aim_dir * MUZZLE_OFFSET
	spawn_pos.y = global_position.y
	bullet.setup(spawn_pos, aim_dir)

	EventBus.bullet_fired.emit("player",
		Vector2(global_position.x, global_position.z),
		atan2(aim_dir.x, aim_dir.z))
	EventBus.ammo_changed.emit("primary", stats.magazine_current)


func _start_reload() -> void:
	if _is_reloading:
		return
	_is_reloading  = true
	_reload_timer  = RELOAD_TIME


func _finish_reload() -> void:
	_is_reloading = false
	stats.do_reload()
	EventBus.ammo_changed.emit("primary", stats.magazine_current)


# ── PESO ──────────────────────────────────────────────────────────────────────

func _update_weight() -> void:
	## inventory_weight_factor = loot (da InventorySystem, Sprint 3)
	##                         + contributo munizioni (immediato).
	## Quando caricatore e riserva sono pieni: +40% peso → accelerazione ridotta.
	## Quando completamente a secco: peso minimo → massima agilità (ma vulnerabile).
	var ammo_bonus: float = stats.ammo_weight_pct() * DroneStats.AMMO_MAX_WEIGHT_BONUS
	inventory_weight_factor = inventory_loot_factor + ammo_bonus


# ── SHIELD ────────────────────────────────────────────────────────────────────

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("shield_toggle"):
		_toggle_shield()


func _toggle_shield() -> void:
	if stats.shield_max <= 0.0:
		return
	shield_active = not shield_active
	if visual:
		visual.set_shield_visible(shield_active)


func _process_shield(delta: float) -> void:
	if shield_active:
		_drain_battery(SHIELD_BATTERY_DRAIN * delta)
	if _shield_regen_cooldown_timer > 0.0:
		_shield_regen_cooldown_timer -= delta
	elif stats.shield_current < stats.shield_max and stats.shield_regen_rate > 0.0:
		stats.shield_current = minf(
			stats.shield_max,
			stats.shield_current + stats.shield_regen_rate * delta
		)


# ── DANNO & MORTE ─────────────────────────────────────────────────────────────

## Chiamato da nemici/trappole per infliggere danno.
func take_damage(amount: float) -> void:
	if state == DroneState.DEAD:
		return
	var effective: float = stats.apply_damage(amount)
	_shield_regen_cooldown_timer = SHIELD_REGEN_COOLDOWN
	if effective > 0.0:
		EventBus.drone_damaged.emit(effective)
	if stats.is_dead():
		_die("dead")
	else:
		_enter_hurt()


func _on_drone_damaged(_amount: float) -> void:
	_enter_hurt()


func _enter_hurt() -> void:
	if state == DroneState.DEAD:
		return
	state = DroneState.HURT
	_hurt_timer = HURT_DURATION
	if visual:
		visual.play_hurt_flash()


func _process_hurt_timer(delta: float) -> void:
	if state != DroneState.HURT:
		return
	_hurt_timer -= delta
	if _hurt_timer <= 0.0:
		state = DroneState.ALIVE


func _die(reason: String) -> void:
	state = DroneState.DEAD
	velocity = Vector3.ZERO
	if visual:
		visual.play_death()
	GameManager.end_run(reason)
	EventBus.drone_died.emit()


# ── DEBUG ─────────────────────────────────────────────────────────────────────

func _update_debug() -> void:
	if not OS.is_debug_build():
		return
	DebugOverlay.set_value("HP",      "%.0f / %.0f" % [stats.current_hp, stats.max_hp])
	DebugOverlay.set_value("Battery", "%.1f%%" % (stats.battery_pct() * 100.0))
	DebugOverlay.set_value("Shield",  "%.0f / %.0f" % [stats.shield_current, stats.shield_max])
	DebugOverlay.set_value("State",   DroneState.keys()[state] + (" [SPRINT]" if _sprinting else ""))
	DebugOverlay.set_value("Speed",   "%.2f u/s" % Vector2(velocity.x, velocity.z).length())
	DebugOverlay.set_value("Weight",  "%.2fx" % inventory_weight_factor)
	var reload_str: String = " [RELOAD %.1fs]" % _reload_timer if _is_reloading else ""
	DebugOverlay.set_value("Ammo",    "%d/%d  riserva:%d%s" % [
		stats.magazine_current, stats.magazine_size, stats.ammo_reserve, reload_str])
	DebugOverlay.set_value("Pos",     "%.1f, %.1f" % [global_position.x, global_position.z])
