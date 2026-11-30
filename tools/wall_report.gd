extends RefCounted
## Çöküş duvarı dengesi raporu (M6-12): tools/wall_balance.gd ilk karede yükler. Tablo Markdown'dır;
## architecture.md §8.4'teki eski / yeni özeti bundan çıkarılır.

const LIBRARY_PATH: String = "res://data/chunks/chunk_library.tres"
const SECTORS_PATH: String = "res://data/sectors/sector_catalog.tres"
const MUSIC_PATH: String = "res://data/music/music_catalog.tres"
const UPGRADES_PATH: String = "res://data/upgrades/upgrade_catalog.tres"
const DEFAULT_SEEDS: int = 48
const TABLE_HEADER: String = "| Sektör | Sürünme | Profil | Mıknatıs | Kural | Gerilim " \
		+ "| Yakalanan | Ort. mesafe |"
const TABLE_RULE: String = "| --- | --- | --- | --- | --- | --- | --- | --- |"


## Raporu basar; çıkış kodu döndürür.
func run(root: Node, args: PackedStringArray) -> int:
	var seeds: int = DEFAULT_SEEDS
	var sectors: SectorCatalog = load(SECTORS_PATH) as SectorCatalog
	# Sürünme denemesi yalnızca bellekte: katalog kopyalanır, dosyaya yazılmaz.
	sectors = sectors.duplicate(true) as SectorCatalog
	for arg: String in args:
		var value: String = arg.get_slice("=", 1)
		if arg.begins_with("--seeds="):
			seeds = value.to_int()
		elif arg.begins_with("--creep="):
			sectors.def_at(value.get_slice(":", 0).to_int()).wall_creep = \
					value.get_slice(":", 1).to_float()
	var tuning: TuningConfig = Earnings.tuning
	var upgrades: UpgradeCatalog = load(UPGRADES_PATH) as UpgradeCatalog
	var economy: EconomyModel = EconomyModel.new(load(LIBRARY_PATH) as ChunkLibrary, sectors,
			load(MUSIC_PATH) as MusicCatalog, tuning, upgrades)
	economy.sample_maps(root, seeds)
	var model: WallModel = WallModel.new(economy, sectors, tuning)
	var none: RunLoadout = RunLoadout.new()
	var levels: Dictionary[StringName, int] = {&"magnet": upgrades.get_def(&"magnet").max_level()}
	var full: RunLoadout = RunLoadout.from_levels(upgrades, levels)
	print("Başlangıç %.0f m, en fazla %.0f m, gerilim < %.0f m, Glimmer itişi %.1f m; %d tohum." % [
		tuning.wall_start_distance, tuning.wall_max_distance, tuning.wall_tension_distance,
		tuning.glimmer_push, seeds,
	])
	print("")
	print(TABLE_HEADER)
	print(TABLE_RULE)
	for sector: int in range(1, sectors.count() + 1):
		var creep: float = sectors.def_at(sector).wall_creep
		for profile: EconomyModel.Profile in EconomyModel.profiles():
			for loadout: RunLoadout in [none, full]:
				for old_rule: bool in [false, true]:
					if loadout == none and old_rule:
						continue
					var chance: float = WallModel.push_chance(economy, profile, loadout, old_rule)
					var result: WallModel.Result = model.simulate(sector, creep, chance)
					print("| S%d | %.3f | %s | %s | %s | %%%.1f | %%%.1f | %.1f |" % [
						sector, creep, profile.id, "tam" if loadout == full else "yok",
						"eski" if old_rule else "yeni", 100.0 * result.tension,
						100.0 * result.caught, result.mean_gap,
					])
	return 0
