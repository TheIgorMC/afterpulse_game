# AFTERPULSE — Full Development Plan
## From Concept to Polished Extraction Roguelike

---

## OVERVIEW

**Genre:** Sci-fi isometric extraction roguelike  
**Engine:** Godot 4.x (recommended) or Unity 6  
**Target Platforms:** PC (Windows/macOS/Linux), later console  
**Solo Dev Tool:** Claude Code (Anthropic) for entire cycle  
**Estimated Timeline:** ~18–24 months to v1.0 (solo/small team)

---

## PHASE 0 — FOUNDATION & TOOLING
### Duration: 2–3 weeks

**Goals:** Set up the full project skeleton so Claude Code can operate efficiently across the entire codebase.

### Tasks
- [ ] Initialize Godot 4 project with Git repo
- [ ] Define folder structure (`/src`, `/assets`, `/scenes`, `/data`, `/tests`)
- [ ] Set up Claude Code with project context files:
  - `CLAUDE.md` — project summary, coding conventions, glossary
  - `ARCHITECTURE.md` — scene tree, autoloads, signal bus
- [ ] Configure CI-lite: basic export script + asset pipeline
- [ ] Establish data-driven design pattern: all stats, loot tables, enemies in JSON/Resources
- [ ] Create `GameManager`, `EventBus`, `SaveManager` autoloads (stubs)
- [ ] Isometric camera rig (locked angle, zoom, pan constraints)

### Claude Code Usage
- Generate boilerplate autoload singletons
- Scaffold GDScript class templates
- Write initial `CLAUDE.md` context from specs

---

## PHASE 1 — CORE PROTOTYPE (ALPHA 0.1)
### Duration: 6–8 weeks

**Goal:** Drone moves, picks up loot, returns to base. Feels like something.

### 1.1 — Drone Controller
- [ ] Grid-free isometric movement (8-directional, smooth)
- [ ] Collision with walls, obstacles
- [ ] Drone camera follow with look-ahead
- [ ] Basic stamina/battery drain while moving
- [ ] Drone hurt state + death (return-to-base trigger)

### 1.2 — World & Sector System
- [ ] Hand-crafted test corridor (one sector)
- [ ] Sector entry/exit portals
- [ ] Static object placement (crates, barrels, wreckage)
- [ ] Breakable containers with loot spawns
- [ ] Fog of war (per-sector reveal)

### 1.3 — Loot & Inventory
- [ ] Resource types defined as data (JSON)
- [ ] Item pickup (proximity + input)
- [ ] Inventory grid UI (drag-drop optional at this stage)
- [ ] Weight/carry limit system
- [ ] Extraction: return to base deposits inventory

### 1.4 — ATOM (Stub)
- [ ] ATOM dialogue system (event-triggered text)
- [ ] 10 placeholder lines across 3 event types
- [ ] UI: corner text box with typewriter effect

### 1.5 — HUD
- [ ] Battery bar
- [ ] Inventory counter
- [ ] Minimap (static for now)
- [ ] Sector ID / zone label

**Milestone:** Playable loop — enter sector, loot, return, see resources in base.

---

## PHASE 2 — COMBAT & ENEMIES (ALPHA 0.2)
### Duration: 6–8 weeks

### 2.1 — Weapon System
- [ ] Hitscan ranged weapon (T1)
- [ ] Projectile weapon (T2)
- [ ] Melee arm (Basher, T1)
- [ ] Weapon data schema: tier, damage, firerate, range, ammo type
- [ ] Ammo management
- [ ] Weapon swap (1 active weapon + sidearm)
- [ ] Visual muzzle flash, hit sparks (simple particles)

### 2.2 — Enemy Framework
- [ ] Enemy base class: HP, detection radius, state machine
- [ ] States: Idle → Alert → Chase → Attack → Dead
- [ ] Enemy types (Phase 2):
  - Scavenger Human (melee)
  - Patrol Drone (ranged)
  - Turret (static, ranged)
- [ ] Death drops (loot table integration)
- [ ] Enemy spawner (sector-seeded, deterministic)

### 2.3 — Drone Combat Feel
- [ ] Knockback on hits
- [ ] Damage flash + screen shake
- [ ] Audio stubs (placeholder SFX)
- [ ] Shield layer (T3 drone ability, toggle)

### 2.4 — Extraction Under Pressure
- [ ] Enemy aggro on extraction point
- [ ] Extraction countdown timer (hold to extract)
- [ ] "Hot extraction" bonus loot or risk/reward choice

**Milestone:** Full combat loop. Enter, fight, loot, extract or die.

---

## PHASE 3 — PROGRESSION & UPGRADES (ALPHA 0.3)
### Duration: 5–6 weeks

### 3.1 — Apartment Base
- [ ] Base scene: visual representation of apartment tiers
- [ ] Tier upgrade system (resource cost → unlock)
- [ ] Upgrade stations: Drone Bay, Weapon Bench, Mod Lab, Storage
- [ ] Visual changes per tier (tier 0 = dark/bare, tier 5 = glowing/fortified)

### 3.2 — Drone Upgrade Tree
- [ ] Drone tier progression (T0 → T10)
- [ ] Stat scaling system (HP, speed, shield, mod slots)
- [ ] Visual drone skin changes per tier

### 3.3 — Weapon & Mod System
- [ ] Mod data schema: tier, effect type, stat deltas, side effects
- [ ] Mod slot installation UI
- [ ] Weapon + mod fusion mechanic (UI + logic)
- [ ] Fusion result: tier+1, random buff + debuff
- [ ] Rarity system: Common / Rare / Epic / Legendary

### 3.4 — Meta-Progression
- [ ] Persistent unlocks across runs (apartment tier survives death)
- [ ] Drone lost on death (permadeath lite: body recovery mission)
- [ ] Run score + stats summary screen

**Milestone:** Full upgrade loop. Resources spent on meaningful choices.

---

## PHASE 4 — WORLD BUILDING & PROCEDURAL GEN (BETA 0.4)
### Duration: 8–10 weeks

### 4.1 — Procedural Sector Generator
- [ ] Room-based dungeon gen (BSP or Wave Function Collapse)
- [ ] Sector type biomes: Residential, Industrial, Military, Megacorp
- [ ] Loot pool per biome
- [ ] Pre-authored set pieces injected into procedural layouts
- [ ] Sector seed system (shareable runs)

### 4.2 — Zone Ring System
- [ ] Concentric zone map (outer→inner city)
- [ ] Zone unlock gates (boss kills required)
- [ ] Zone difficulty scaling
- [ ] Zone-specific enemy sets and visual themes

### 4.3 — Boss System
- [ ] Boss base class: phases, arenas, telegraphed attacks
- [ ] Phase 1 bosses:
  - **SWARM KING** — corrupted drone swarm, splits on damage
  - **MECH PATROL MK-IV** — slow, heavily armored, area denial
- [ ] Boss arenas (hand-crafted, injected into procedural zones)
- [ ] Boss loot: guaranteed legendary or unique drop

### 4.4 — Environmental Storytelling
- [ ] Snippet system: collectible lore items
- [ ] Snippet log viewer (in-base UI)
- [ ] Environmental props that hint at lore (Takumi/Voxon signage, crashed drones)

**Milestone:** 3 distinct zones, 2 bosses, replayable with variety.

---

## PHASE 5 — ATOM AI & AUDIO (BETA 0.5)
### Duration: 4–5 weeks

### 5.1 — ATOM Full System
- [ ] Behavior tracking: stealth score, aggression score per run
- [ ] Tone state machine (6 tones, transitions based on scores)
- [ ] Full dialogue library: 200+ lines across all tones + events
- [ ] TTS integration (ElevenLabs API or local TTS stub)
- [ ] Glitch/corrupt visual effect on ATOM UI for Madman tone
- [ ] ATOM memory: references past run behavior

### 5.2 — Audio Design
- [ ] Adaptive music system (calm exploration → tense combat → extraction)
- [ ] Procedural music layers (stems that blend)
- [ ] SFX pass: weapons, movement, UI, drone, enemies
- [ ] ATOM voice mixing: ducking music on ATOM speak
- [ ] Audio bus: SFX / Music / Voice with separate volume controls

**Milestone:** ATOM feels alive. Audio sells the atmosphere.

---

## PHASE 6 — POLISH & VISUAL PASS (RC 0.8)
### Duration: 6–8 weeks

### 6.1 — Visual Polish
- [ ] Final low-poly asset pass (drone, enemies, environment props)
- [ ] Toon shader + post-process outline pipeline
- [ ] Zone-specific color grading (LUT per zone)
- [ ] Particle system pass: explosions, pickups, extraction portal
- [ ] Drone destruction animation (shatter/smoke)

### 6.2 — UI/UX Pass
- [ ] Full UI skin: cyberpunk-industrial theme
- [ ] Animated menus (main menu, settings, run summary)
- [ ] Tooltip system for items and mods
- [ ] Accessibility: colorblind mode, font scale, controller remapping

### 6.3 — Feel & Juice
- [ ] Screen shake profiles (hit, explosion, boss entry)
- [ ] Hit stop (brief freeze on strong hits)
- [ ] Haptic feedback stubs (for future controller support)
- [ ] ATOM portrait animations (idle, speaking, glitched)

**Milestone:** Screenshots look good. Streamers would play this.

---

## PHASE 7 — CO-OP & NETWORKING (Optional / v1.1)
### Duration: 6–8 weeks (post-launch)

- [ ] Godot multiplayer peer setup (ENet or WebSocket)
- [ ] Second engineer drone (limited control, different kit)
- [ ] Shared loot / split loot modes
- [ ] Synced ATOM dialogue (one ATOM, shared tone)
- [ ] Host/join lobby UI

---

## PHASE 8 — QA, RELEASE PREP & LAUNCH (v1.0)
### Duration: 4–6 weeks

- [ ] Full playtest pass: 3 full runs per zone
- [ ] Bug tracking (GitHub Issues)
- [ ] Performance profiling (60fps target on mid-range GPU)
- [ ] Steam page: capsule art, screenshots, trailer (OBS recording pass)
- [ ] Build pipeline: Windows + Linux export via Godot CLI
- [ ] Itch.io early access page (optional soft-launch)
- [ ] Press kit

---

## CLAUDE CODE INTEGRATION GUIDE

### How to Use Claude Code Throughout Development

#### Project Context File (`CLAUDE.md` — keep at repo root)
```
# AFTERPULSE — Claude Code Context
Engine: Godot 4.x (GDScript)
Architecture: Autoload singletons (GameManager, EventBus, SaveManager)
Data: All game data in /data/*.json (never hardcode stats)
Signals: Use EventBus for cross-system communication
Style: snake_case, no var shadowing, typed GDScript
```

#### Claude Code Workflow Per Phase
1. **Scaffold**: "Create a GDScript class for EnemyBase with state machine stubs"
2. **Implement**: "Implement the Chase state using NavigationAgent2D"
3. **Test**: "Write a test scene that spawns 5 enemies and verifies they path correctly"
4. **Refactor**: "Refactor WeaponSystem to read from JSON data files instead of hardcoded values"
5. **Debug**: Paste error + context, get targeted fix

#### Recommended Claude Code Commands
```bash
# Start each session with context refresh
claude "Review CLAUDE.md and ARCHITECTURE.md, then help me implement [feature]"

# For procedural systems
claude "Generate a BSP dungeon generator in GDScript that outputs a Dictionary of rooms"

# For data
claude "Generate a complete loot_tables.json for the Industrial biome based on our resource types"

# For ATOM
claude "Write 20 ATOM dialogue lines for the Raw Humor tone triggered by enemy_killed event"
```

---

## DATA ARCHITECTURE

### File Structure
```
/data
  /enemies/         — enemy_human.json, enemy_drone.json
  /weapons/         — weapon_basher.json, weapon_pulse_rifle.json
  /mods/            — mod_overdrive.json, mod_shield_regen.json
  /loot_tables/     — industrial.json, residential.json
  /sectors/         — sector_definitions.json
  /upgrades/        — apartment_tiers.json, drone_tiers.json
  /atom/            — atom_lines.json (keyed by tone + event)
  /snippets/        — snippet_001.json ... snippet_NNN.json
```

### Weapon Schema (example)
```json
{
  "id": "pulse_rifle_t2",
  "name": "VX Pulse Rifle",
  "tier": 2,
  "damage": 18,
  "firerate": 4.5,
  "range": 14,
  "ammo_type": "energy_cell",
  "mod_slots": 1,
  "corporation": "voxon"
}
```

---

## RISK REGISTER

| Risk | Mitigation |
|---|---|
| Scope creep | Lock Phase milestones; co-op is post-v1.0 |
| Proc-gen quality | Pre-authored set pieces guarantee memorable moments |
| ATOM feels flat | Use Claude Code to bulk-generate + curate dialogue |
| Performance (many enemies) | Enemy pooling + LOD stubs from Phase 2 |
| Solo burnout | Monthly playable builds; share with 2–3 playtester friends |

---

## SUMMARY MILESTONES

| Version | Milestone | ETA |
|---|---|---|
| Alpha 0.1 | Core extraction loop | Month 2 |
| Alpha 0.2 | Combat functional | Month 4 |
| Alpha 0.3 | Upgrade loop complete | Month 6 |
| Beta 0.4 | Procedural world, 2 bosses | Month 9 |
| Beta 0.5 | ATOM + audio | Month 11 |
| RC 0.8 | Full visual + polish pass | Month 15 |
| v1.0 | Launch | Month 18–20 |
