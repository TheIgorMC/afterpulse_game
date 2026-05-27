## DataLoader — carica e cachea tutti i file JSON in /data/ all'avvio.
## Usare get_data("categoria/id") per accedere ai dati. Esempio: get_data("enemies/enemy_scavenger")
extends Node

# Cache: chiave = "categoria/filename_senza_estensione", valore = Dictionary parsed
var _cache: Dictionary = {}

# Prefisso percorso dati (res://)
const DATA_ROOT: String = "res://data/"

# Elenco di tutte le sottocartelle da caricare al boot
const DATA_DIRS: PackedStringArray = [
	"enemies",
	"weapons",
	"mods",
	"loot_tables",
	"sectors",
	"upgrades",
	"atom",
	"snippets",
]


func _ready() -> void:
	_load_all()


## Ritorna il dizionario dati per la chiave specificata, o {} se non trovato.
## Esempio: DataLoader.get_data("weapons/weapon_basher")
func get_data(key: String) -> Dictionary:
	if _cache.has(key):
		return _cache[key]
	push_warning("DataLoader: chiave non trovata in cache: '%s'" % key)
	return {}


## Ritorna tutti i dati di una categoria come Array di Dictionary.
## Esempio: DataLoader.get_all("enemies")  →  [{id:"enemy_scavenger",...}, ...]
func get_all(category: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for key: String in _cache.keys():
		if key.begins_with(category + "/"):
			result.append(_cache[key])
	return result


## Ritorna true se la chiave esiste in cache.
func has_data(key: String) -> bool:
	return _cache.has(key)


## Forza il reload di tutti i JSON (utile in dev per hot-reload).
func reload_all() -> void:
	_cache.clear()
	_load_all()


# ── PRIVATO ────────────────────────────────────────────────────────────────────

func _load_all() -> void:
	var total: int = 0
	for dir_name: String in DATA_DIRS:
		var count: int = _load_directory(dir_name)
		total += count
		if count > 0:
			print("DataLoader: caricati %d file da /data/%s/" % [count, dir_name])
	print("DataLoader: caricamento completato — %d voci in cache." % total)


func _load_directory(dir_name: String) -> int:
	var dir_path: String = DATA_ROOT + dir_name
	var dir: DirAccess = DirAccess.open(dir_path)
	if dir == null:
		push_warning("DataLoader: cartella non trovata: '%s'" % dir_path)
		return 0
	var count: int = 0
	dir.list_dir_begin()
	var file_name: String = dir.get_next()
	while file_name != "":
		if not dir.current_is_dir() and file_name.ends_with(".json"):
			var key: String = dir_name + "/" + file_name.get_basename()
			var full_path: String = dir_path + "/" + file_name
			var parsed: Variant = _load_json(full_path)
			if parsed != null:
				_cache[key] = parsed
				count += 1
		file_name = dir.get_next()
	dir.list_dir_end()
	return count


func _load_json(path: String) -> Variant:
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error("DataLoader: impossibile aprire '%s'" % path)
		return null
	var content: String = file.get_as_text()
	file.close()
	var parsed: Variant = JSON.parse_string(content)
	if parsed == null:
		push_error("DataLoader: JSON non valido in '%s'" % path)
		return null
	return parsed
