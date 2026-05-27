# AFTERPULSE — Piano di Lavoro: da 0% a 50%
### "Tutto funziona. Mancano solo texture definitive e suoni."

---

## Cos'è il 50%?

Al 50% il gioco è **completamente giocabile** dall'inizio alla fine:
- Tutti i sistemi di gioco implementati e funzionanti
- Loop di estrazione completo (entra → saccheggia → combatti → estrai → upgradi)
- Progressione meta completa (permadeath lite, upgrade base/drone)
- Generazione procedurale attiva con 4 biomi e 2 boss
- ATOM con sistema di tono completo e +200 linee di dialogo
- UI funzionale (anche se non rifinita)
- **Asset placeholder accettati:** sprite solidi colorati, geometrie semplici, tilesets procedurali flat, audio con beep/silenzio o SFX royalty-free temporanei

Quello che rimane al 50% (il secondo blocco):
- Texture e sprite definitivi (pass artistico completo)
- Musica e SFX definitivi
- Shader, post-processing, VFX pass
- UI/UX polish (animazioni, skin finale)
- QA, performance profiling, build di lancio

---

## Standard Asset Placeholder

| Categoria | Standard accettato al 50% |
|---|---|
| Drone | Sprite rettangolare cyan con freccia direzionale |
| Nemici | Sprite colorati per tipo (rosso=scavenger, arancio=patrol, grigio=turret) |
| Tileset settore | Tileset flat 16x16 monocromatico (grigio scuro pavimento, scuro muro) |
| Oggetti/crate | Quadrati colorati con icona ASCII |
| UI | Rettangoli piatti + font monospazio (Share Tech Mono già previsto) |
| Effetti | `CPUParticles2D` con parametri base — niente shader custom |
| Audio | Beep sintetici generati via `AudioStreamGenerator` in GDScript, o pack royalty-free (OpenGameArt) |
| Musica | Loop ambient procedurale (1 traccia per stato: esplorazione / combattimento / base) |

---

## Struttura Sprint

> Ogni sprint dura **1–2 settimane** di lavoro focalizzato.
> Ogni sprint ha un **gate di uscita**: il criterio minimo per considerarlo chiuso.

---

## SPRINT 0 — Fondamenta & Struttura (1 sett.)

**Obiettivo:** Il progetto Godot gira, tutti i file base esistono, nessun autoload crasha.

### File da creare

```
Godot/afterpulse/
├── project.godot              (già esistente — aggiornare autoloads)
├── src/
│   ├── autoloads/
│   │   ├── game_manager.gd    ← stato run, score, zona corrente
│   │   ├── event_bus.gd       ← tutti i segnali del catalogo CLAUDE.md
│   │   ├── save_manager.gd    ← salvataggio/caricamento JSON su disco
│   │   └── data_loader.gd     ← carica e cachea tutti i JSON in /data
│   └── utils/
│       ├── math_utils.gd
│       └── debug_overlay.gd
└── data/
    ├── enemies/
    │   ├── enemy_scavenger.json
    │   ├── enemy_patrol_drone.json
    │   └── enemy_turret.json
    ├── weapons/
    │   ├── weapon_basher.json
    │   ├── weapon_pulse_rifle_t1.json
    │   └── weapon_pulse_rifle_t2.json
    ├── mods/
    │   ├── mod_overdrive.json
    │   ├── mod_shield_regen.json
    │   └── mod_ammo_save.json
    ├── loot_tables/
    │   ├── residential.json
    │   ├── industrial.json
    │   ├── military.json
    │   └── megacorp.json
    ├── sectors/
    │   └── sector_definitions.json
    ├── upgrades/
    │   ├── apartment_tiers.json
    │   └── drone_tiers.json
    ├── atom/
    │   └── atom_lines.json    (stub con 5 linee per evento)
    └── snippets/
        ├── snippet_001.json
        └── snippet_002.json
```

### Prompt Claude Code utili

```
"Crea i 4 autoload GDScript per Afterpulse: GameManager, EventBus, SaveManager, DataLoader.
 Usa strict typed GDScript. EventBus deve contenere tutti i segnali in CLAUDE.md.
 DataLoader deve caricare JSON da /data al boot e restituirli via get_data(key)."

"Genera tutti i file JSON in /data/ usando i seguenti schemi [incolla schemi da CLAUDE.md]."
```

### Gate di uscita ✓
- [ ] Godot apre il progetto senza errori
- [ ] `DataLoader.get_data("enemies/enemy_scavenger")` ritorna il dizionario corretto
- [ ] `EventBus` emette un segnale di test senza crash
- [ ] `SaveManager` scrive e rilegge un file su disco

---

## SPRINT 1 — Drone Controller & Camera (1 sett.)

**Obiettivo:** Il drone si muove nello spazio isometrico. La camera lo segue.

### File da creare

```
src/drone/
├── drone_controller.gd    ← movimento 8-dir, collisioni
├── drone_stats.gd         ← HP, batteria, calore, velocità (da JSON)
└── drone_visual.gd        ← sprite + animazioni stato (idle/move/hurt/dead)

scenes/
├── main.tscn
└── drone_test.tscn        ← scena di test isolata

src/utils/
└── iso_camera.gd          ← camera isometrica fissa, follow con look-ahead
```

### Dettagli implementativi chiave

- Movimento: `CharacterBody2D` + `move_and_slide()`, direzione da input 8-direzionale trasformata in coordinate iso
- Camera: `Camera2D` con `position_smoothing_enabled`, offset look-ahead nella direzione di movimento
- Batteria: drain passivo ogni `_physics_process`, emette `EventBus.drone_battery_changed(pct)`
- Morte: emette `EventBus.drone_died()`, trigger animazione + ritorno alla base

### Gate di uscita ✓
- [ ] Drone si muove in 8 direzioni con movimento fluido (no jitter)
- [ ] Collide correttamente con StaticBody2D
- [ ] Batteria scende e il segnale viene emesso correttamente
- [ ] Camera segue il drone con smoothing visibile

---

## SPRINT 2 — Settore Test & Fog of War (2 sett.)

**Obiettivo:** Un settore giocabile con casse, portali e fog of war.

### File da creare

```
src/world/
├── sector_manager.gd      ← gestisce caricamento/scaricamento settori
├── sector_data.gd         ← Resource con metadati settore (biome, seed, ecc.)
├── extraction_zone.gd     ← zona estrazione: collider + hold-timer
└── fog_of_war.gd          ← rivelazione per raggio attorno al drone

scenes/
├── sector_test.tscn       ← settore hand-crafted per test
└── extraction_zone.tscn

src/world/objects/
├── breakable_container.gd ← cassa: HP, si rompe, spawna loot
└── static_prop.gd         ← barrel, wreckage ecc. (solo collisione)
```

### Note sul tileset
Usare `TileMapLayer` di Godot 4 con tileset placeholder:
- **Floor:** colore `#1a2030` (grigio-blu scuro)
- **Wall:** colore `#0a1018` con bordo chiaro — generabile con `Image` + `ImageTexture` in GDScript

### Gate di uscita ✓
- [ ] Drone cammina nel settore hand-crafted senza passare attraverso i muri
- [ ] Le casse si rompono (click o colpo) e mostrano particelle placeholder
- [ ] Il portale di estrazione è visibile e il drone può avvicinarsi
- [ ] Il fog of war si rivela attorno al drone in movimento

---

## SPRINT 3 — Loot & Sistema Inventario (1 sett.)

**Obiettivo:** Il drone raccoglie oggetti, l'inventario si aggiorna, l'estrazione deposita tutto.

### File da creare

```
src/loot/
├── loot_item.gd           ← Resource con id, tipo, peso, tier
├── loot_spawner.gd        ← spawna loot da una loot_table JSON
└── inventory_system.gd    ← Array di LootItem, peso totale, limite

src/ui/
├── inventory_ui.gd        ← griglia UI (InventorySlot x N)
└── pickup_prompt.gd       ← "Press E to pick up [item]"

scenes/ui/
├── inventory_ui.tscn
└── hud_fragment_inventory.tscn
```

### Flusso pickup
```
LootItem (Area2D) → body_entered → mostra prompt
Player preme E → item_picked_up emesso su EventBus
InventorySystem riceve segnale → aggiunge item → inventory_changed
HUD riceve inventory_changed → aggiorna contatore
```

### Gate di uscita ✓
- [ ] Drone si avvicina a un item, appare prompt "E"
- [ ] Picking up aggiorna l'inventario UI
- [ ] Superato il limite di peso: pickup negato con feedback visivo
- [ ] Estrazione (Sprint 2) deposita tutto: inventario svuotato, risorse in base

---

## SPRINT 4 — HUD Completo & ATOM Stub (1 sett.)

**Obiettivo:** HUD leggibile. ATOM dice qualcosa quando succede qualcosa.

### File da creare

```
src/ui/
├── hud.gd                 ← nodo radice HUD, coordina tutti i sub-panel
├── battery_bar.gd         ← ProgressBar stile neon
├── heat_bar.gd            ← barra calore arma
├── minimap_renderer.gd    ← renderizza fog/room visited su TextureRect 128x128
└── atom_dialogue_player.gd ← typewriter effect, coda messaggi, timeout

scenes/ui/
└── hud.tscn

src/atom/
├── atom_controller.gd     ← stub: riceve eventi EventBus → sceglie linea random → emette
└── atom_tone_manager.gd   ← stub: ritorna sempre "neutral" per ora
```

### Gate di uscita ✓
- [ ] Battery bar si aggiorna in real-time
- [ ] Minimap mostra almeno una dot per il drone
- [ ] ATOM stampa una linea con typewriter effect su `drone_damaged`
- [ ] ATOM stampa una linea su `item_picked_up`

---

## SPRINT 5 — Sistema Armi (2 sett.)

**Obiettivo:** Tre armi funzionanti, gestione munizioni, swap arma.

### File da creare

```
src/drone/
├── weapon_system.gd       ← gestisce arma attiva + sidearm, ammo, heat
└── weapons/
    ├── weapon_base.gd     ← base class: fire(), reload(), get_data()
    ├── weapon_hitscan.gd  ← raycast istantaneo (Pulse Rifle T1)
    ├── weapon_projectile.gd ← bullet fisico (Pulse Rifle T2)
    └── weapon_melee.gd    ← area melee (Basher)

src/loot/
└── bullet.gd              ← proiettile: velocità, danno, lifetime

scenes/
└── bullet.tscn
```

### Gestione calore
- Ogni sparo aumenta `heat` in `DroneStats`
- Superate soglia → **overheat**: arma bloccata per N secondi
- Calore scende passivamente se non si spara
- `EventBus.drone_heat_changed(pct)` aggiorna HUD

### Gate di uscita ✓
- [ ] Pulse Rifle T1 spara raycast, colpisce StaticBody con flash particelle
- [ ] Pulse Rifle T2 spara proiettile visibile che viaggia
- [ ] Basher ha attacco melee con area hit
- [ ] Swap arma con Q
- [ ] Overheat blocca il fuoco e mostra feedback HUD
- [ ] Munizioni si consumano; raccogliere `ammo_item` le ricarica

---

## SPRINT 6 — Framework Nemici (2 sett.)

**Obiettivo:** Tre nemici funzionanti con AI di base, state machine, drop loot.

### File da creare

```
src/enemies/
├── enemy_base.gd          ← CharacterBody2D + state machine + HP + detection
├── enemy_scavenger.gd     ← melee, insegue, carica
├── enemy_patrol_drone.gd  ← ranged, vola (ignora obstacle nav), spara
├── enemy_turret.gd        ← statica, rotazione torretta, spara
├── enemy_spawner.gd       ← spawna nemici da lista, seeded per settore
└── enemy_bullet.gd        ← proiettile nemico (riusa bullet.gd con flag nemico)

scenes/enemies/
├── enemy_scavenger.tscn
├── enemy_patrol_drone.tscn
└── enemy_turret.tscn
```

### State Machine

```
IDLE → (detection_range hit) → ALERT → (closer) → CHASE → (attack_range) → ATTACK
ATTACK → (fuori range) → CHASE
ATTACK → (HP <= 0) → DEAD → emette enemy_killed + spawna loot
```

Usare `NavigationAgent2D` per Scavenger. Patrol Drone usa movimento diretto (lerp verso target).

### Gate di uscita ✓
- [ ] Scavenger insegue il drone e lo colpisce
- [ ] Patrol Drone spara proiettili al drone
- [ ] Turret si gira verso il drone e spara
- [ ] Tutti e tre droppano loot dalla loot_table corretta
- [ ] Nemici spawnahno da `EnemySpawner` con seed deterministico
- [ ] `EventBus.enemy_killed(type, pos)` viene emesso correttamente

---

## SPRINT 7 — Combat Feel & Estrazione sotto Pressione (1 sett.)

**Obiettivo:** Combattere si sente impattante. Estrarre con nemici aggroed è teso.

### File da creare / modificare

```
src/drone/
└── combat_feedback.gd     ← screen shake, damage flash, knockback

src/world/
└── extraction_zone.gd     ← aggiornare: aggro nemici durante hold, hot extraction bonus
```

### Dettagli

- **Screen shake:** `Camera2D.offset` + noise su `_process`, profili: hit_light / hit_heavy / explosion
- **Damage flash:** `drone_visual.gd` modulate bianco per 0.1s
- **Knockback:** `CharacterBody2D.velocity += direction * force` sul drone
- **Hit stop:** freeze di 3 frame (`Engine.time_scale = 0`) su colpi pesanti
- **Hot extraction:** se nemici in aggro durante hold → bonus loot tier+1 con probabilità 30%
- **Shield (T3):** toggle con `F`, assorbe danno, drain batteria accelerata

### Gate di uscita ✓
- [ ] Ricevere danno produce flash + shake percepibile
- [ ] Knockout sente "peso"
- [ ] Tener E all'extraction zone con nemici vicini: timer compare, nemici si aggruppano
- [ ] "Hot extraction" mostra notifica e loot bonus

---

## SPRINT 8 — Base Appartamento & Sistema Upgrade (2 sett.)

**Obiettivo:** La base è navigabile. Si possono spendere risorse per potenziare drone e appartamento.

### File da creare

```
src/base/
├── apartment_base.gd      ← scena base: gestisce tier, unlock stazioni
├── upgrade_station.gd     ← base class stazione (interagibile)
├── drone_bay.gd           ← stazione upgrade drone
├── weapon_bench.gd        ← stazione fusione/mod armi
├── mod_lab.gd             ← stazione installazione mod
└── storage_system.gd      ← deposito risorse persistente (SaveManager)

src/ui/
├── upgrade_menu.gd        ← menu upgrade drone (tier tree)
├── fusion_ui.gd           ← drag-drop due item → fusione
└── storage_ui.gd          ← vista magazzino risorse

scenes/
└── base.tscn
```

### Sistema Fusione
```
Weapon A (tier N) + Weapon B (tier N) → Weapon (tier N+1)
Bonus: random da pool_buffs
Malus: random da pool_debuffs
Mostra preview risultato prima di confermare
```

### Gate di uscita ✓
- [ ] Base è navigabile (drone si muove nella scena base)
- [ ] Spendere risorse al Drone Bay aumenta un tier stat del drone
- [ ] Fusione di due armi T1 produce un'arma T2 con buff+debuff randomici
- [ ] Lo storage mostra le risorse depositate dall'ultima run
- [ ] Upgrade appartamento (tier 0→1) visivamente cambia la scena base

---

## SPRINT 9 — Meta-Progressione & Run Summary (1 sett.)

**Obiettivo:** La morte ha peso. Le run hanno una storia. Il ciclo completo funziona.

### File da creare

```
src/base/
└── run_summary.gd         ← calcola score, statistiche run

src/world/
└── body_recovery.gd       ← missione opzionale: recupera drone perso

scenes/ui/
├── run_summary.tscn       ← schermata riepilogo fine run
└── death_screen.tscn      ← overlay morte

src/autoloads/
└── save_manager.gd        ← aggiornare: salva tier appartamento, drone perso, stats totali
```

### Flusso morte
```
drone_died emesso →
GameManager.end_run("dead") →
SaveManager salva: appartamento tier (mantieni), drone tier (perdi) →
Run summary screen →
Ritorna alla base con drone tier-1 →
(opzionale) body_recovery mission disponibile nel menu
```

### Gate di uscita ✓
- [ ] Morire porta alla run summary con stats (kill, loot, zona raggiunta)
- [ ] Ricominciare: appartamento ha tier salvato, drone è di tier inferiore
- [ ] Body recovery mission compare nel menu base dopo una morte
- [ ] Score run viene calcolato e mostrato

---

## SPRINT 10 — Generazione Procedurale Settori (3 sett.)

**Obiettivo:** Ogni run genera settori diversi, deterministici dal seed.

### File da creare

```
src/world/
├── room_generator.gd      ← BSP dungeon gen → Array[Rect2] rooms + connettori
├── sector_assembler.gd    ← prende rooms BSP + inietta set-piece + tilemap
├── set_piece_library.gd   ← carica set-piece hand-crafted da /scenes/set_pieces/
├── biome_config.gd        ← definisce palette colori, nemici, loot per bioma
└── sector_seed_manager.gd ← genera seed da run_id + zone_id + sector_index

scenes/set_pieces/
├── set_piece_lab_crash.tscn
├── set_piece_voxon_outpost.tscn
└── set_piece_residential_block.tscn
```

### Algoritmo BSP (semplificato)
1. Rect2 root (intera mappa)
2. Taglia ricorsivamente in 2 stanze (min size: 8x8 tiles)
3. Connetti stanze adiacenti con corridoi
4. Inietta 1–2 set-piece random nelle stanze più grandi
5. Piazza spawn nemici, loot, casse in posizioni valide
6. Aggiungi portale entrata + portale uscita/estrazione

### Gate di uscita ✓
- [ ] Due seed diversi generano mappe visivamente diverse
- [ ] Stesso seed genera sempre la stessa mappa
- [ ] Nessuna stanza isolata (tutte raggiungibili)
- [ ] I set-piece si integrano senza sovrascrivere muri critici
- [ ] I biomi hanno palette visiva distinta (anche con asset placeholder)

---

## SPRINT 11 — Zone Ring System & Boss (2 sett.)

**Obiettivo:** 3 zone progressive con difficoltà crescente. 2 boss funzionanti.

### File da creare

```
src/world/
├── zone_map.gd            ← mappa ad anelli, unlock gates, difficoltà
└── zone_config.gd         ← Resource: nemici, bioma, loot multiplier per zona

src/enemies/bosses/
├── boss_base.gd           ← fasi, arena, telegrafazione attacchi
├── boss_swarm_king.gd     ← si divide sui danni, spawna swarmlet
└── boss_mech_patrol.gd    ← lento, blindato, area denial con mine

scenes/bosses/
├── arena_swarm_king.tscn  ← arena hand-crafted
└── arena_mech_patrol.tscn

data/
├── boss_swarm_king.json
└── boss_mech_patrol.json
```

### Gate di uscita ✓
- [ ] Zona 1 (outer) sbloccata di default, Zona 2 richiede kill boss Zona 1
- [ ] Swarm King si divide in 2 swarmlet al 50% HP, 4 al 25% HP
- [ ] Mech Patrol piazza mine che esplodono dopo 3s
- [ ] Entrambi droppano loot leggendario garantito
- [ ] Zone 1/2/3 hanno nemici diversi e difficoltà scalata

---

## SPRINT 12 — Snippet & Environmental Storytelling (1 sett.)

**Obiettivo:** Il mondo ha storia. I collectible lore funzionano.

### File da creare

```
src/world/
└── snippet_item.gd        ← collectible lore, apre log viewer

src/ui/
└── snippet_log_ui.gd      ← lista snippet trovati, testo espanso on-click

data/snippets/
└── (generare 20 snippet JSON completi — contenuto narrativo)
```

### Contenuto snippet (esempi da generare)
- Diari di sopravvissuti post-Pulse
- Documenti corporativi Takumi/Voxon pre-Pulse
- Log malfunzionamenti droni
- Messaggi personali trovati nei rifugi

### Gate di uscita ✓
- [ ] Snippet appare nel settore come collectible interagibile
- [ ] Raccoglierlo apre il log viewer in base con il testo completo
- [ ] 20 snippet distribuiti su 4 biomi

---

## SPRINT 13 — ATOM Sistema Completo (2 sett.)

**Obiettivo:** ATOM ha una personalità vera. Il tono cambia dinamicamente. 200+ linee.

### File da creare / completare

```
src/atom/
├── atom_controller.gd         ← versione finale: routing eventi → linee
├── atom_tone_manager.gd       ← versione finale: calcola tono da scores
├── atom_behaviour_tracker.gd  ← traccia aggression_score, stealth_score, ecc.
└── atom_memory.gd             ← ricorda comportamento run precedente

data/atom/
└── atom_lines.json            ← completare con 200+ linee per tono×evento

src/ui/
└── atom_ui.gd                 ← box ATOM con effetto glitch per tono "madman"
```

### Distribuzione dialoghi (~200 linee target)

| Evento | Linee totali |
|---|---|
| `start` | 24 (6 per tono) |
| `loot` | 20 |
| `enemy_spot` | 20 |
| `kill` | 24 |
| `damage` | 20 |
| `low_hp` | 20 |
| `extract` | 20 |
| `idle` | 30 |
| `boss_enter` | 12 |
| `death` | 10 |
| **Totale** | **200** |

### Prompt Claude Code per generare dialoghi

```
"Sei ATOM — Autonomous Task Operative Manager. Sei un'AI da combattimento,
 sardonico, logoro dalla guerra, leggermente fuori di testa. Il tuo operatore
 è Giovanni che pilota un drone in una città post-apocalittica.
 
 Scrivi 20 linee per il tono 'madman' (aggression score >40) triggerate dall'evento 'kill'.
 ATOM fa commenti disturbanti, ride, fa paragoni assurdi, ma è always on-mission.
 Ritorna JSON array di stringhe."
```

### Gate di uscita ✓
- [ ] Tono cambia correttamente tra le 6 modalità in base ai tracker
- [ ] Nessuna linea si ripete per 5+ eventi consecutivi (shuffle anti-ripetizione)
- [ ] Tono `madman` attiva effetto glitch sull'UI di ATOM
- [ ] ATOM ricorda se sei morto nell'ultima run (linea specifica al run_start)

---

## SPRINT 14 — Audio Stub & Adaptive Music (1 sett.)

**Obiettivo:** Il gioco non è silenzioso. Ogni azione ha un suono, anche se placeholder.

### File da creare

```
src/audio/
├── audio_manager.gd       ← autoload audio: play_sfx(id), play_music(state)
├── sfx_library.gd         ← mappa id → AudioStream
└── adaptive_music.gd      ← state machine: exploration/combat/extraction/base

assets/audio/
├── sfx/
│   ├── shoot_hitscan.wav  (royalty-free o generato)
│   ├── shoot_projectile.wav
│   ├── melee_hit.wav
│   ├── drone_hurt.wav
│   ├── pickup.wav
│   ├── ui_click.wav
│   └── extraction_complete.wav
└── music/
    ├── loop_exploration.ogg
    ├── loop_combat.ogg
    └── loop_base.ogg
```

**Fonte SFX placeholder consigliata:** [freesound.org](https://freesound.org) (CC0) o generazione sintetica via GDScript `AudioStreamGenerator`

### Adaptive Music Logic
```
exploration → (enemy in aggro range) → combat
combat → (nessun nemico da 5s) → exploration
extraction_zone entered → extraction sting
base scene → base loop
```

### Gate di uscita ✓
- [ ] Sparare produce suono
- [ ] Raccogliere loot produce suono
- [ ] Musica transita fluida tra stati exploration/combat
- [ ] Audio bus separati: SFX / Music / Voice (ATOM)

---

## Riepilogo Timeline

| Sprint | Contenuto | Durata | Settimane cumul. |
|---|---|---|---|
| 0 | Foundation & Struttura | 1 sett. | 1 |
| 1 | Drone Controller & Camera | 1 sett. | 2 |
| 2 | Settore Test & Fog of War | 2 sett. | 4 |
| 3 | Loot & Inventario | 1 sett. | 5 |
| 4 | HUD & ATOM Stub | 1 sett. | 6 |
| 5 | Sistema Armi | 2 sett. | 8 |
| 6 | Framework Nemici | 2 sett. | 10 |
| 7 | Combat Feel & Estrazione | 1 sett. | 11 |
| 8 | Base & Upgrade System | 2 sett. | 13 |
| 9 | Meta-Progressione | 1 sett. | 14 |
| 10 | Generazione Procedurale | 3 sett. | 17 |
| 11 | Zone System & Boss | 2 sett. | 19 |
| 12 | Snippet & Lore | 1 sett. | 20 |
| 13 | ATOM Completo | 2 sett. | 22 |
| 14 | Audio Stub & Adaptive Music | 1 sett. | 23 |
| **Totale** | | **~23 sett.** | |

---

## Milestone di Verifica (Playtest Gates)

### Milestone A — Alpha 0.1 (fine Sprint 4)
> "Entra in un settore, saccheggia una cassa, torna alla base, vedi le risorse."

### Milestone B — Alpha 0.2 (fine Sprint 7)
> "Entra, uccidi 3 nemici di tipo diverso con 2 armi diverse, estrai sotto pressione."

### Milestone C — Alpha 0.3 (fine Sprint 9)
> "Muori intenzionalmente. Riprendi. La base è migliorata. Il drone è di tier inferiore. Recupera il drone."

### Milestone D — Beta 0.4 (fine Sprint 11)
> "Completa una run su Zona 1 procedurale, affronta un boss, passa a Zona 2."

### Milestone E — Beta 0.5 = 50% (fine Sprint 14)
> "Gioca 3 run complete. ATOM usa toni diversi. La musica reagisce al contesto. Tutto funziona."

---

## Cosa Rimane Dopo il 50%

| Blocco | Contenuto |
|---|---|
| **Art Pass** | Sprite definitivi drone/nemici, tileset pittorici per bioma, VFX shader |
| **Audio definitivo** | Composizione musicale originale, SFX mixati professionalmente, voice ATOM |
| **UI/UX Polish** | Skin cyberpunk completa, animazioni menu, tooltip, accessibilità |
| **Boss aggiuntivi** | Boss Zona 2/3 (non pianificati in questa roadmap) |
| **Co-op** | (v1.1 post-lancio) |
| **QA & Launch** | Playtest pass, profiling 60fps, Steam page, build Windows/Linux/macOS |

---

*Documento generato il 27/05/2026 — da aggiornare a ogni sprint completato.*
