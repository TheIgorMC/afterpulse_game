## GameManager — gestisce lo stato globale della run corrente.
## Traccia score, kill, zona, e coordina inizio/fine run con SaveManager.
extends Node

# ── STATO RUN ─────────────────────────────────────────────────────────────────
## True se una run è attiva (drone in un settore).
var run_active: bool = false
## ID zona corrente (1 = outer ring, aumenta verso il centro).
var current_zone_id: int = 1
## Indice del settore corrente dentro la zona.
var current_sector_id: int = 0
## Seed della run corrente (determina la generazione procedurale).
var run_seed: int = 0

# ── STATISTICHE RUN CORRENTE ───────────────────────────────────────────────────
## Numero di nemici uccisi in questa run.
var kills: int = 0
## Numero totale di oggetti raccolti in questa run.
var loot_collected: int = 0
## Danno totale subito in questa run.
var damage_taken: float = 0.0
## Timestamp di avvio run (per calcolare durata).
var run_start_time: float = 0.0
## Punteggio aggregato della run (calcolato a fine run).
var run_score: int = 0

# ── TRACKER COMPORTAMENTO (per ATOM ToneManager) ──────────────────────────────
## Score aggressività: sale con ogni kill, scende col tempo passivo.
var aggression_score: float = 0.0
## Score stealth: sale col tempo senza kill e senza danni subiti.
var stealth_score: float = 0.0

const AGGRESSION_PER_KILL: float = 5.0
const AGGRESSION_DECAY_PER_SECOND: float = 0.5
const STEALTH_GAIN_PER_SECOND: float = 0.2
const STEALTH_RESET_ON_KILL: float = 0.0


func _ready() -> void:
	EventBus.enemy_killed.connect(_on_enemy_killed)
	EventBus.drone_damaged.connect(_on_drone_damaged)
	EventBus.run_ended.connect(_on_run_ended)


func _process(delta: float) -> void:
	if not run_active:
		return
	aggression_score = maxf(0.0, aggression_score - AGGRESSION_DECAY_PER_SECOND * delta)
	stealth_score += STEALTH_GAIN_PER_SECOND * delta


## Avvia una nuova run. Chiama questo alla partenza verso un settore.
func start_run(zone: int, seed: int) -> void:
	run_active = true
	current_zone_id = zone
	run_seed = seed
	kills = 0
	loot_collected = 0
	damage_taken = 0.0
	aggression_score = 0.0
	stealth_score = 0.0
	run_start_time = Time.get_ticks_msec() / 1000.0
	EventBus.run_started.emit(zone, seed)


## Termina la run corrente. reason: "extracted" | "dead" | "battery_dead".
func end_run(reason: String) -> void:
	if not run_active:
		return
	run_active = false
	run_score = _calculate_score(reason)
	EventBus.run_ended.emit(reason)
	SaveManager.save_run_result(reason, run_score, _build_run_stats())


## Torna il dizionario con le statistiche finali della run.
func get_run_stats() -> Dictionary:
	return _build_run_stats()


func _on_enemy_killed(_enemy_type: String, _position: Vector2) -> void:
	kills += 1
	aggression_score += AGGRESSION_PER_KILL
	stealth_score = STEALTH_RESET_ON_KILL


func _on_drone_damaged(amount: float) -> void:
	damage_taken += amount
	stealth_score = 0.0


func _on_run_ended(_reason: String) -> void:
	pass  # gestito da end_run


func _calculate_score(reason: String) -> int:
	var base: int = kills * 100 + loot_collected * 10
	var time_bonus: int = 0
	var duration: float = (Time.get_ticks_msec() / 1000.0) - run_start_time
	if duration > 0.0:
		time_bonus = int(10000.0 / maxf(duration, 1.0))
	var extraction_bonus: int = 500 if reason == "extracted" else 0
	return base + time_bonus + extraction_bonus


func _build_run_stats() -> Dictionary:
	return {
		"kills": kills,
		"loot_collected": loot_collected,
		"damage_taken": damage_taken,
		"score": run_score,
		"zone_reached": current_zone_id,
		"duration": (Time.get_ticks_msec() / 1000.0) - run_start_time,
	}
