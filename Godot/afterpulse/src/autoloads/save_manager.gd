## SaveManager — gestisce la persistenza dei dati tra le sessioni.
## Salva e carica: tier appartamento, tier drone, risorse in storage, stats totali.
extends Node

const SAVE_PATH: String = "user://afterpulse_save.json"

# ── DATI PERSISTENTI ──────────────────────────────────────────────────────────
## Tier appartamento corrente (sopravvive alla morte).
var apartment_tier: int = 0
## Tier drone corrente (si azzera/riduce alla morte).
var drone_tier: int = 0
## Risorse depositate nello storage della base.
var storage: Dictionary = {}
## Unlocks sbloccati (dizionario id: bool).
var unlocks: Dictionary = {}
## Statistiche totali accumulate su tutte le run.
var lifetime_stats: Dictionary = {
	"total_runs": 0,
	"total_kills": 0,
	"total_extractions": 0,
	"total_deaths": 0,
	"best_score": 0,
}
## Dati dell'ultima run (per la schermata di summary).
var last_run_result: Dictionary = {}
## True se il corpo del drone è recuperabile (corpo recovery mission disponibile).
var body_recovery_available: bool = false
## Tier del drone perso (usato dalla body recovery mission).
var lost_drone_tier: int = 0


func _ready() -> void:
	load_game()


## Salva tutti i dati persistenti su disco.
func save_game() -> void:
	var data: Dictionary = {
		"apartment_tier": apartment_tier,
		"drone_tier": drone_tier,
		"storage": storage,
		"unlocks": unlocks,
		"lifetime_stats": lifetime_stats,
		"body_recovery_available": body_recovery_available,
		"lost_drone_tier": lost_drone_tier,
	}
	var file: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(data, "\t"))
		file.close()
	else:
		push_error("SaveManager: impossibile aprire il file di salvataggio per scrittura.")


## Carica i dati dal disco. Se il file non esiste, usa i default.
func load_game() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var file: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.READ)
	if not file:
		push_error("SaveManager: impossibile aprire il file di salvataggio per lettura.")
		return
	var content: String = file.get_as_text()
	file.close()
	var parsed: Variant = JSON.parse_string(content)
	if parsed == null or not parsed is Dictionary:
		push_error("SaveManager: file di salvataggio corrotto o formato non valido.")
		return
	var data: Dictionary = parsed
	apartment_tier = data.get("apartment_tier", 0)
	drone_tier = data.get("drone_tier", 0)
	storage = data.get("storage", {})
	unlocks = data.get("unlocks", {})
	lifetime_stats = data.get("lifetime_stats", lifetime_stats)
	body_recovery_available = data.get("body_recovery_available", false)
	lost_drone_tier = data.get("lost_drone_tier", 0)


## Aggiunge risorse allo storage. Chiamato da InventorySystem all'estrazione.
func deposit_resources(resources: Dictionary) -> void:
	for item_id: String in resources:
		storage[item_id] = storage.get(item_id, 0) + resources[item_id]
	save_game()


## Rimuove risorse dallo storage. Ritorna false se non ci sono abbastanza risorse.
func spend_resources(costs: Dictionary) -> bool:
	for item_id: String in costs:
		if storage.get(item_id, 0) < costs[item_id]:
			return false
	for item_id: String in costs:
		storage[item_id] -= costs[item_id]
	save_game()
	return true


## Sblocca un upgrade/feature per id. Salva automaticamente.
func unlock(id: String) -> void:
	unlocks[id] = true
	save_game()


## Ritorna true se un unlock è attivo.
func is_unlocked(id: String) -> bool:
	return unlocks.get(id, false)


## Chiamato da GameManager a fine run. Aggiorna stats lifetime e gestisce morte drone.
func save_run_result(reason: String, score: int, stats: Dictionary) -> void:
	last_run_result = stats.duplicate()
	last_run_result["reason"] = reason
	last_run_result["score"] = score
	lifetime_stats["total_runs"] = lifetime_stats.get("total_runs", 0) + 1
	lifetime_stats["total_kills"] = lifetime_stats.get("total_kills", 0) + stats.get("kills", 0)
	if reason == "extracted":
		lifetime_stats["total_extractions"] = lifetime_stats.get("total_extractions", 0) + 1
	else:
		lifetime_stats["total_deaths"] = lifetime_stats.get("total_deaths", 0) + 1
		_handle_drone_death()
	if score > lifetime_stats.get("best_score", 0):
		lifetime_stats["best_score"] = score
	save_game()


## Gestisce la perdita del drone alla morte.
func _handle_drone_death() -> void:
	if drone_tier > 0:
		body_recovery_available = true
		lost_drone_tier = drone_tier
		drone_tier = max(0, drone_tier - 1)
	else:
		body_recovery_available = false
		lost_drone_tier = 0


## Gestisce il recupero del corpo del drone (body recovery mission completata).
func recover_drone_body() -> void:
	if not body_recovery_available:
		return
	drone_tier = lost_drone_tier
	body_recovery_available = false
	lost_drone_tier = 0
	save_game()


## Cancella tutti i dati di salvataggio (debug / new game).
func reset_save() -> void:
	apartment_tier = 0
	drone_tier = 0
	storage = {}
	unlocks = {}
	lifetime_stats = {
		"total_runs": 0,
		"total_kills": 0,
		"total_extractions": 0,
		"total_deaths": 0,
		"best_score": 0,
	}
	last_run_result = {}
	body_recovery_available = false
	lost_drone_tier = 0
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(SAVE_PATH)
