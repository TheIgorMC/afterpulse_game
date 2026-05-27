## MathUtils — funzioni matematiche e di conversione isometrica usate in tutto il progetto.
class_name MathUtils
extends RefCounted


# ── CONVERSIONE ISOMETRICA ─────────────────────────────────────────────────────
## Converte coordinate world 2D in coordinate isometriche schermo.
## Usa la proiezione 2:1 standard (64x32 tile).
static func world_to_iso(world: Vector2) -> Vector2:
	return Vector2(
		world.x - world.y,
		(world.x + world.y) * 0.5
	)


## Converte coordinate isometriche schermo in world 2D.
static func iso_to_world(iso: Vector2) -> Vector2:
	return Vector2(
		(iso.x + iso.y * 2.0) * 0.5,
		(iso.y * 2.0 - iso.x) * 0.5
	)


# ── ANGOLI ────────────────────────────────────────────────────────────────────
## Ritorna l'angolo in radianti dal vettore di input WASD verso il mouse.
## Utile per il facing del drone.
static func angle_to_mouse(from: Vector2, mouse_pos: Vector2) -> float:
	return from.angle_to_point(mouse_pos)


## Normalizza un angolo in [-PI, PI].
static func normalize_angle(angle: float) -> float:
	while angle > PI:
		angle -= TAU
	while angle < -PI:
		angle += TAU
	return angle


# ── RANDOMICO PESATO ──────────────────────────────────────────────────────────
## Ritorna l'indice di un array di pesi usando una selezione pesata.
## entries: Array di Dictionary con chiave "weight": int
static func weighted_random(entries: Array, rng: RandomNumberGenerator) -> int:
	if entries.is_empty():
		return -1
	var total_weight: int = 0
	for entry: Dictionary in entries:
		total_weight += entry.get("weight", 1)
	var roll: int = rng.randi_range(0, total_weight - 1)
	var cumulative: int = 0
	for i: int in range(entries.size()):
		cumulative += entries[i].get("weight", 1)
		if roll < cumulative:
			return i
	return entries.size() - 1


# ── GEOMETRIA ─────────────────────────────────────────────────────────────────
## Ritorna true se il punto è dentro il rettangolo con margine.
static func point_in_rect_margin(point: Vector2, rect: Rect2, margin: float) -> bool:
	return rect.grow(margin).has_point(point)


## Lerp clamped tra a e b usando t in [0, 1].
static func lerp_clamped(a: float, b: float, t: float) -> float:
	return lerpf(a, b, clampf(t, 0.0, 1.0))


## Ritorna un Vector2 random dentro un cerchio di raggio r.
static func random_in_circle(radius: float, rng: RandomNumberGenerator) -> Vector2:
	var angle: float = rng.randf_range(0.0, TAU)
	var r: float = sqrt(rng.randf()) * radius
	return Vector2(cos(angle) * r, sin(angle) * r)
