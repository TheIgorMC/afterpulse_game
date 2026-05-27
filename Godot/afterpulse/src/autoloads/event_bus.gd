## EventBus — unico punto di comunicazione cross-sistema per Afterpulse.
## Tutti i segnali del gioco vivono qui. Mai chiamare sistemi direttamente: usa sempre i segnali.
extends Node

# ── DRONE ──────────────────────────────────────────────────────────────────────
## Emesso quando il drone subisce danno.
signal drone_damaged(amount: float)
## Emesso quando il drone muore (HP <= 0 o batteria = 0).
signal drone_died()
## Emesso ogni frame quando la batteria cambia. pct in range [0.0, 1.0].
signal drone_battery_changed(pct: float)
## Emesso ogni frame quando il calore dell'arma cambia. pct in range [0.0, 1.0].
signal drone_heat_changed(pct: float)
## Emesso quando il drone recupera HP dallo shield.
signal drone_healed(amount: float)
## Emesso quando lo shield viene attivato o disattivato.
signal drone_shield_toggled(active: bool)

# ── LOOT & INVENTARIO ──────────────────────────────────────────────────────────
## Emesso quando il drone raccoglie un oggetto.
signal item_picked_up(item_id: String)
## Emesso ogni volta che l'inventario cambia (pickup, drop, deposito).
signal inventory_changed()
## Emesso quando il giocatore inizia la sequenza di estrazione (tiene E).
signal extraction_started()
## Emesso quando l'estrazione si completa con successo.
signal extraction_completed()
## Emesso quando un tentativo di pickup fallisce (es. inventario pieno).
signal pickup_failed(reason: String)

# ── COMBATTIMENTO ─────────────────────────────────────────────────────────────
## Emesso quando un nemico viene ucciso.
signal enemy_killed(enemy_type: String, position: Vector2)
## Emesso ogni volta che viene sparato un proiettile.
signal bullet_fired(owner: String, position: Vector2, angle: float)
## Emesso quando il drone entra in overheat.
signal weapon_overheated()
## Emesso quando il drone esce dall'overheat.
signal weapon_cooled_down()
## Emesso quando le munizioni cambiano.
signal ammo_changed(ammo_type: String, amount: int)

# ── ATOM ──────────────────────────────────────────────────────────────────────
## Emesso per triggerare una linea di dialogo ATOM. category corrisponde ai tasti in atom_lines.json.
signal atom_event(category: String)
## Emesso quando ATOM finisce di "parlare" (typewriter completato).
signal atom_dialogue_finished()

# ── META / SESSIONE ────────────────────────────────────────────────────────────
## Emesso quando la run finisce. reason: "extracted" | "dead" | "battery_dead".
signal run_ended(reason: String)
## Emesso quando la run inizia.
signal run_started(zone_id: int, seed: int)
## Emesso quando il drone cambia zona.
signal zone_changed(zone_id: int)
## Emesso quando viene acquistato un upgrade.
signal upgrade_purchased(upgrade_id: String)
## Emesso quando la scena base diventa attiva (tra le run).
signal base_entered()
## Emesso quando il drone parte per un settore.
signal sector_entered(sector_id: int, zone_id: int)
