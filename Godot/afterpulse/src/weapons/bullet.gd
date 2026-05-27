## Bullet — proiettile incandescente sparato dal drone.
## Area3D con SphereMesh a emissione calda (arancione/bianco).
## Si muove in linea retta, si distrugge su impatto o a max range.
class_name Bullet
extends Area3D

# ── PARAMETRI ─────────────────────────────────────────────────────────────────
const SPEED:     float = 32.0    # unità mondo/secondo
const MAX_RANGE: float = 34.0    # unità mondo prima di autodistruggersi
const RADIUS:    float = 0.065   # raggio della sfera visuale

# Colori emissione: partono bianchi/gialli e appaiono come plasma incandescente
const COL_CORE:  Color = Color(1.0, 0.95, 0.7,  1.0)
const COL_GLOW:  Color = Color(1.0, 0.50, 0.05, 1.0)

# ── STATO ─────────────────────────────────────────────────────────────────────
var _direction: Vector3 = Vector3.FORWARD
var _traveled:  float   = 0.0

# Gruppo da ignorare negli impatti (il drone che ha sparato)
var ignore_group: String = "player_drone"


func _ready() -> void:
	collision_layer = 0      # i bullet non occupano un layer (non devono essere rilevati)
	collision_mask  = 1      # rileva qualsiasi PhysicsBody3D sul layer 1 (muri, ostacoli)
	monitoring      = true
	monitorable     = false
	body_entered.connect(_on_body_entered)
	_build_visuals()


func _build_visuals() -> void:
	# ── Sfera principale (core luminoso) ──────────────────────────────────────
	var core_mat := StandardMaterial3D.new()
	core_mat.albedo_color             = COL_CORE
	core_mat.emission_enabled         = true
	core_mat.emission                 = COL_CORE
	core_mat.emission_energy_multiplier = 5.0
	core_mat.roughness                = 0.0
	core_mat.metallic                 = 0.0

	var sphere := SphereMesh.new()
	sphere.radius = RADIUS
	sphere.height = RADIUS * 2.0
	sphere.radial_segments = 8
	sphere.rings           = 4

	var core_mesh := MeshInstance3D.new()
	core_mesh.mesh              = sphere
	core_mesh.material_override = core_mat
	add_child(core_mesh)

	# ── Alone esterno semi-trasparente ────────────────────────────────────────
	var glow_mat := StandardMaterial3D.new()
	glow_mat.albedo_color             = Color(COL_GLOW.r, COL_GLOW.g, COL_GLOW.b, 0.35)
	glow_mat.emission_enabled         = true
	glow_mat.emission                 = COL_GLOW
	glow_mat.emission_energy_multiplier = 2.0
	glow_mat.transparency             = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow_mat.roughness                = 0.0

	var glow_sphere := SphereMesh.new()
	glow_sphere.radius = RADIUS * 2.2
	glow_sphere.height = RADIUS * 4.4
	glow_sphere.radial_segments = 8
	glow_sphere.rings           = 4

	var glow_mesh := MeshInstance3D.new()
	glow_mesh.mesh              = glow_sphere
	glow_mesh.material_override = glow_mat
	add_child(glow_mesh)

	# ── Collision shape ───────────────────────────────────────────────────────
	var col_shape := SphereShape3D.new()
	col_shape.radius = RADIUS * 1.6

	var col := CollisionShape3D.new()
	col.shape = col_shape
	add_child(col)


func _physics_process(delta: float) -> void:
	var step: Vector3 = _direction * SPEED * delta
	global_position  += step
	_traveled        += step.length()
	if _traveled >= MAX_RANGE:
		queue_free()


func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group(ignore_group):
		return
	# TODO Sprint 2: applica danno ai nemici qui
	queue_free()


## Chiamato da DroneController DOPO add_child().
## Imposta posizione e direzione di volo.
func setup(spawn_pos: Vector3, dir: Vector3) -> void:
	global_position = spawn_pos
	var flat: Vector3 = Vector3(dir.x, 0.0, dir.z)
	_direction = flat.normalized() if flat.length() > 0.001 else Vector3.BACK
	# Abilita il monitoring solo dopo il posizionamento per evitare self-hit al spawn
	set_deferred("monitoring", true)
	monitoring = false
