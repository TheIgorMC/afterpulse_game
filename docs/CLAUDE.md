# AFTERPULSE — Claude Code Project Context

> Keep this file at the repo root. Read it at the start of every session.

---

## Project Summary

**AFTERPULSE** is a sci-fi isometric extraction roguelike built in **Godot 4.x (GDScript)**.
The player remote-pilots a drone from a shielded apartment through procedurally generated sectors
of a post-apocalyptic city (Solace-9), looting resources and fighting enemies after a catastrophic
solar event called "The Pulse" destroyed most electronics.

---

## Engine & Language

- **Engine:** Godot 4.x (stable branch)
- **Language:** GDScript (typed, strict mode preferred)
- **Rendering:** Forward+ renderer, isometric camera (fixed angle, no rotation)
- **Target:** PC (Windows / macOS / Linux), 1080p minimum

---

## Coding Conventions

- **Naming:** `snake_case` for variables, functions, signals, file names. `PascalCase` for classes and nodes.
- **Typing:** Always use type hints. `var speed: float = 3.2` not `var speed = 3.2`
- **No magic numbers:** All tunable values must reference a constant or come from a data resource.
- **Signals over direct calls:** Cross-system communication always goes through `EventBus` autoload.
- **No singletons except autoloads:** Never use static variables as global state outside the four autoloads.
- **Comments:** One-line `##` doc comments on all public functions and exported vars.

---

## Autoloads (Global Singletons)

| Name | File | Purpose |
|---|---|---|
| `GameManager` | `src/autoloads/game_manager.gd` | Run state, score, kill count, zone tracking |
| `EventBus` | `src/autoloads/event_bus.gd` | All cross-system signals (single source of truth) |
| `SaveManager` | `src/autoloads/save_manager.gd` | Persistent data: apartment tier, unlocks, run stats |
| `DataLoader` | `src/autoloads/data_loader.gd` | Loads and caches all JSON data files at startup |

---

## Signal Catalogue (EventBus)

Add new signals here as they are created.

```gdscript
# Drone
signal drone_damaged(amount: float)
signal drone_died()
signal drone_battery_changed(pct: float)
signal drone_heat_changed(pct: float)

# Loot & Inventory
signal item_picked_up(item_id: String)
signal inventory_changed()
signal extraction_started()
signal extraction_completed()

# Combat
signal enemy_killed(enemy_type: String, position: Vector2)
signal bullet_fired(owner: String, position: Vector2, angle: float)

# ATOM
signal atom_event(category: String)   # triggers ATOM dialogue

# Meta
signal run_ended(reason: String)       # "extracted" | "dead" | "battery_dead"
signal zone_changed(zone_id: int)
signal upgrade_purchased(upgrade_id: String)
```

---

## Folder Structure

```
afterpulse/
├── CLAUDE.md                  ← YOU ARE HERE
├── ARCHITECTURE.md            ← Scene tree + system diagram
├── project.godot
├── src/
│   ├── autoloads/             ← GameManager, EventBus, SaveManager, DataLoader
│   ├── drone/                 ← DroneController, DroneStats, WeaponSystem
│   ├── enemies/               ← EnemyBase, EnemyScavenger, EnemyPatrol, EnemyTurret
│   ├── world/                 ← SectorManager, RoomGenerator, ExtractionZone
│   ├── loot/                  ← LootItem, LootSpawner, InventorySystem
│   ├── ui/                    ← HUD, MinimapRenderer, InventoryUI, UpgradeMenu
│   ├── atom/                  ← ATOMController, ATOMToneManager, ATOMDialoguePlayer
│   ├── base/                  ← ApartmentBase, UpgradeStation, StorageSystem
│   └── utils/                 ← MathUtils, TileUtils, DebugOverlay
├── scenes/
│   ├── main.tscn
│   ├── sector_test.tscn
│   ├── base.tscn
│   └── ui/
├── assets/
│   ├── sprites/
│   ├── audio/
│   └── shaders/
└── data/
    ├── enemies/               ← enemy_scavenger.json, enemy_patrol.json ...
    ├── weapons/               ← weapon_pulse_rifle.json, weapon_basher.json ...
    ├── mods/                  ← mod_overdrive.json ...
    ├── loot_tables/           ← residential.json, industrial.json, military.json ...
    ├── sectors/               ← sector_definitions.json
    ├── upgrades/              ← apartment_tiers.json, drone_tiers.json
    ├── atom/                  ← atom_lines.json
    └── snippets/              ← snippet_001.json ... snippet_NNN.json
```

---

## Data Schemas

### Enemy (`data/enemies/enemy_*.json`)
```json
{
  "id": "enemy_patrol_drone",
  "display_name": "Patrol Drone",
  "tier": 1,
  "hp": 60,
  "speed": 1.5,
  "radius": 11,
  "detection_range": 240,
  "attack_type": "ranged",
  "damage": 12,
  "attack_range": 280,
  "shoot_interval": 90,
  "drop_xp": 25,
  "loot_table": "enemy_drone_drops",
  "corporation": "voxon"
}
```

### Weapon (`data/weapons/weapon_*.json`)
```json
{
  "id": "pulse_rifle_t2",
  "display_name": "VX Pulse Rifle",
  "tier": 2,
  "damage": 18,
  "firerate": 4.5,
  "range": 14,
  "ammo_type": "energy_cell",
  "mod_slots": 1,
  "heat_per_shot": 8.0,
  "corporation": "voxon"
}
```

### Mod (`data/mods/mod_*.json`)
```json
{
  "id": "mod_overdrive",
  "display_name": "Overdrive Coil",
  "tier": 2,
  "slot_type": "weapon",
  "effect": "firerate_boost",
  "stat_delta": { "firerate": 1.8 },
  "side_effect": "heat_generation_increase",
  "side_delta": { "heat_per_shot": 3.0 },
  "description": "Pushes the firing mechanism beyond rated limits."
}
```

### Loot Table (`data/loot_tables/residential.json`)
```json
{
  "id": "residential",
  "entries": [
    { "item_id": "food_ration",   "weight": 30 },
    { "item_id": "water_bottle",  "weight": 25 },
    { "item_id": "battery_cell",  "weight": 20 },
    { "item_id": "wire_bundle",   "weight": 15 },
    { "item_id": "screw_pack",    "weight": 10 }
  ]
}
```

### ATOM Lines (`data/atom/atom_lines.json`)
```json
{
  "start":       { "neutral": [...], "joking": [...], "raw": [...], "madman": [...] },
  "loot":        { "neutral": [...], "joking": [...] },
  "enemy_spot":  { "neutral": [...], "strategist": [...] },
  "kill":        { "neutral": [...], "raw": [...], "madman": [...] },
  "damage":      { "neutral": [...], "calming": [...] },
  "low_hp":      { "neutral": [...], "calming": [...] },
  "extract":     { "neutral": [...], "joking": [...] },
  "idle":        { "neutral": [...], "joking": [...], "madman": [...] }
}
```

---

## ATOM Tone System

ATOM's tone shifts based on player behaviour tracked each run:

| Tone | Trigger Condition |
|---|---|
| `neutral` | Default / balanced play |
| `calming` | Drone HP < 30% |
| `joking` | Stealth score high, few kills |
| `raw_humor` | Aggression score 20–40 |
| `madman` | Aggression score > 40 OR battery < 15% |
| `strategist` | Player near upgrade station or door |

Scores reset each run. Tone is re-evaluated every 10 seconds.

---

## Key Game Systems

### Extraction Loop
1. Player deploys drone → enters sector
2. Loots resources, fights enemies
3. Reaches extraction zone → holds E for 3 seconds
4. Resources deposited to apartment storage
5. Drone returns to base; upgrade menu becomes available

### Permadeath Lite
- Apartment tier **persists** across deaths
- Drone is **lost** on death (lower tier drone spawned next run)
- Optional "body recovery" mission: enter sector, retrieve lost drone for upgrade carry-over

### Fusion System
- Two items of the same tier can be fused at the Weapon Bench
- Result: `tier + 1` item
- Bonus effect (random from pool) + Debuff (random from pool)
- Reflects "tech compromise" narrative: power at a cost

---

## Useful Claude Code Prompts (copy-paste ready)

```
# Scaffold a new enemy type
"Using EnemyBase as parent, create EnemyScavenger in src/enemies/. 
 It uses melee attack, chases the drone when in range, and reads stats from enemy_scavenger.json via DataLoader."

# Generate ATOM dialogue
"Write 15 ATOM dialogue lines for the 'raw_humor' tone triggered by the 'kill' event. 
 ATOM is sardonic, battle-worn, slightly unhinged. Return as a JSON array of strings."

# Procedural room gen
"Implement a BSP dungeon generator in src/world/room_generator.gd. 
 It should output an Array of Rect2 rooms and a TileMap of floor/wall tiles. 
 Seed must be deterministic from an int input."

# Data validation
"Write a GDScript tool script that validates all JSON files in /data against their schemas 
 and prints errors to the Godot output panel."

# Loot table
"Generate a complete loot_table JSON for the Military biome. 
 Include ammo types, weapon parts, and rare electronics. Use the existing schema."
```

---

## Phase Checklist (Current Progress)

- [ ] Phase 0 — Foundation & Tooling
- [ ] Phase 1 — Core Prototype (Alpha 0.1)
- [ ] Phase 2 — Combat & Enemies (Alpha 0.2)
- [ ] Phase 3 — Progression & Upgrades (Alpha 0.3)
- [ ] Phase 4 — World Building & Procedural Gen (Beta 0.4)
- [ ] Phase 5 — ATOM AI & Audio (Beta 0.5)
- [ ] Phase 6 — Polish & Visual Pass (RC 0.8)
- [ ] Phase 7 — Co-op & Networking (v1.1, optional)
- [ ] Phase 8 — QA, Release Prep & Launch (v1.0)

---

## Glossary

| Term | Meaning |
|---|---|
| The Pulse | Solar event that destroyed most electronics |
| Solace-9 | The city where the game takes place |
| ATOM | AI companion (Autonomous Task Operative Manager) |
| Sector | One procedurally generated level |
| Zone | A ring of the city map; gates unlocked by boss kills |
| Fusion | Combining two same-tier items into a tier+1 item with tradeoffs |
| Snippet | Collectible lore fragment found in the world |
| Hot extraction | Extracting while enemies are actively aggro'd |
| Takumi | Ethical megacorp; made ATOM and KARA kernel |
| Voxon | Ruthless megacorp; made HEXAR and HARMONY kernel |
| Krosi | Biotech corp; experimental implants |