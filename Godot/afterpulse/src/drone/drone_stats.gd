## DroneStats — tiene tutti i parametri numerici del drone corrente.
## Viene popolato da DroneController al boot leggendo drone_tiers.json via DataLoader.
class_name DroneStats
extends Resource

## HP massimi del drone.
@export var max_hp: float = 60.0
## HP correnti.
@export var current_hp: float = 60.0

## Capacità massima batteria (unità arbitrarie, 100 = piena).
@export var battery_max: float = 100.0
## Batteria corrente.
@export var battery_current: float = 100.0
## Consumo batteria per secondo durante il movimento.
@export var battery_drain_per_sec: float = 1.2

## Velocità di movimento (pixel/secondo in screen space).
@export var speed: float = 120.0

## Shield massimo (0 = nessuno shield).
@export var shield_max: float = 0.0
## Shield corrente.
@export var shield_current: float = 0.0
## Tasso di rigenerazione shield per secondo (quando non si subisce danno).
@export var shield_regen_rate: float = 0.0

## Slot mod disponibili.
@export var mod_slots: int = 0
## Slot arma (1 = solo primaria, 2 = primaria + sidearm).
@export var weapon_slots: int = 1

## Tier corrente del drone (0–5).
@export var tier: int = 0

# ── MUNIZIONI ─────────────────────────────────────────────────────────────────
## Capienza massima del caricatore.
@export var magazine_size: int    = 12
## Rounds nel caricatore corrente.
@export var magazine_current: int = 12
## Riserva massima di munizioni fuori dal caricatore.
@export var ammo_reserve_max: int = 60
## Riserva corrente.
@export var ammo_reserve: int     = 60
## Contributo peso massimo delle munizioni (1.0 = pieno → +40% peso totale).
const AMMO_MAX_WEIGHT_BONUS: float = 0.40


## Carica le stats dal JSON del tier specificato.
func load_from_tier(drone_tier: int) -> void:
	tier = drone_tier
	var tiers_data: Dictionary = DataLoader.get_data("upgrades/drone_tiers")
	if tiers_data.is_empty():
		push_error("DroneStats: impossibile caricare drone_tiers.json")
		return
	var tiers_list: Array = tiers_data.get("tiers", [])
	for tier_data: Dictionary in tiers_list:
		if tier_data.get("tier", -1) == drone_tier:
			_apply_tier_data(tier_data)
			return
	push_error("DroneStats: tier %d non trovato in drone_tiers.json" % drone_tier)


## Applica il danno tenendo conto dello shield. Ritorna il danno effettivo subito all'HP.
func apply_damage(amount: float) -> float:
	var absorbed: float = minf(shield_current, amount)
	shield_current -= absorbed
	var remaining: float = amount - absorbed
	current_hp = maxf(0.0, current_hp - remaining)
	return remaining


## Ritorna true se il drone è morto.
func is_dead() -> bool:
	return current_hp <= 0.0


## Ritorna true se la batteria è esaurita.
func is_battery_dead() -> bool:
	return battery_current <= 0.0


## Percentuale HP corrente [0.0, 1.0].
func hp_pct() -> float:
	return current_hp / max_hp if max_hp > 0.0 else 0.0


## Percentuale batteria corrente [0.0, 1.0].
func battery_pct() -> float:
	return battery_current / battery_max if battery_max > 0.0 else 0.0


## Percentuale shield corrente [0.0, 1.0].
func shield_pct() -> float:
	return shield_current / shield_max if shield_max > 0.0 else 0.0


## Percentuale peso munizioni corrente [0.0, 1.0].
## 1.0 = caricatore pieno + riserva piena (peso massimo).
## 0.0 = completamente a secco (massima agilità).
func ammo_weight_pct() -> float:
	var total: int     = magazine_current + ammo_reserve
	var total_max: int = magazine_size + ammo_reserve_max
	if total_max <= 0:
		return 0.0
	return float(total) / float(total_max)


## Carica rounds dalla riserva nel caricatore. Ritorna i rounds effettivamente caricati.
func do_reload() -> int:
	var needed: int   = magazine_size - magazine_current
	var loaded: int   = mini(needed, ammo_reserve)
	magazine_current += loaded
	ammo_reserve     -= loaded
	return loaded


func _apply_tier_data(data: Dictionary) -> void:
	max_hp = float(data.get("max_hp", 60))
	current_hp = max_hp
	speed = float(data.get("speed", 120))
	battery_max = float(data.get("battery_max", 100))
	battery_current = battery_max
	battery_drain_per_sec = float(data.get("battery_drain_per_sec", 1.2))
	shield_max = float(data.get("shield_max", 0))
	shield_current = shield_max
	shield_regen_rate = float(data.get("shield_regen_rate", 0.0))
	mod_slots = int(data.get("mod_slots", 0))
	weapon_slots = int(data.get("weapon_slots", 1))
	magazine_size    = int(data.get("magazine_size", 12))
	magazine_current = magazine_size
	ammo_reserve_max = int(data.get("ammo_reserve_max", 60))
	ammo_reserve     = ammo_reserve_max
