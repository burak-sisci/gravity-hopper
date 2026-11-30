extends GdUnitTestSuite
## Çöküş duvarı dengesi (M6-12, ADR-116; GDD §14; benzetim tools/wall_model.gd): gerçek ayar,
## sektörler ve parça kütüphanesiyle benzetilen oyuncu her sektörde hedef bantta kalır. Sürünme,
## Glimmer itişi, başlangıç / en fazla / gerilim mesafesi ya da parçalardaki Glimmer'lar değişip
## denge bozulursa bu test düşer.
## Bantlar (Claude'un önerisi, kullanıcıya "gözden geçir" notuyla sunuldu): düzenli oyuncu
## (EconomyModel "regular", yolundaki Glimmer'ın %60'ını alır) mıknatıssız gerilimi (duvar 20 m'den
## yakın: vinyet ve ses) sektörle artarak yaşar, duvar onu en çok şu oranda yakalar. Tam
## mıknatısla gerilim en az alt sınır kadar sürer (D-13: mıknatıs duvarı kaçırmaz).
## Seçilen değerlerde (2026-11-30): gerilim S1 %8,0 · S2 %12,3 · S3 %22,8 · S4 %40,1 · S5 %47,2 ·
## S6 %44,4; yakalanan S6'da %2,1, ötekilerde 0. Eski sürünmeyle (S4 0,675, S5–S6 0,8) S5'te
## gerilim %85,6, yakalanan %45,8 (bantların dışında).

const LIBRARY: ChunkLibrary = preload("res://data/chunks/chunk_library.tres")
const SECTORS: SectorCatalog = preload("res://data/sectors/sector_catalog.tres")
const MUSIC: MusicCatalog = preload("res://data/music/music_catalog.tres")
const UPGRADES: UpgradeCatalog = preload("res://data/upgrades/upgrade_catalog.tres")
## Rapordaki gibi 48 tohum (yakalanma oranının çözünürlüğü 1/48 ≈ %2,1).
const SEEDS: int = 48
## Sektör başına gerilim payı bandı (alt, üst; 0–1) ve en çok yakalanma oranı.
const TENSION: Array[Vector2] = [Vector2(0.05, 0.20), Vector2(0.08, 0.30), Vector2(0.15, 0.40),
		Vector2(0.30, 0.55), Vector2(0.35, 0.60), Vector2(0.35, 0.60)]
const MAX_CAUGHT: Array[float] = [0.0, 0.0, 0.0, 0.05, 0.05, 0.10]

var _economy: EconomyModel
var _model: WallModel


func before() -> void:
	_economy = EconomyModel.new(LIBRARY, SECTORS, MUSIC, Earnings.tuning, UPGRADES)
	_economy.sample_maps(self, SEEDS)
	_model = WallModel.new(_economy, SECTORS, Earnings.tuning)


func test_bands_cover_every_sector() -> void:
	assert_int(TENSION.size()).is_equal(SECTORS.count())
	assert_int(MAX_CAUGHT.size()).is_equal(SECTORS.count())


func test_regular_player_without_magnet_stays_in_the_bands() -> void:
	var problems: Array[String] = []
	var chance: float = WallModel.push_chance(_economy, _regular(), RunLoadout.new(), false)
	for sector: int in range(1, SECTORS.count() + 1):
		var result: WallModel.Result = _model.simulate(sector, _creep(sector), chance)
		var band: Vector2 = TENSION[sector - 1]
		if result.tension < band.x or result.tension > band.y:
			problems.append("S%d: gerilim %%%.1f, bant %%%.0f–%%%.0f" % [
				sector, 100.0 * result.tension, 100.0 * band.x, 100.0 * band.y])
		if result.caught > MAX_CAUGHT[sector - 1]:
			problems.append("S%d: yakalanan %%%.1f, en çok %%%.0f" % [
				sector, 100.0 * result.caught, 100.0 * MAX_CAUGHT[sector - 1]])
	assert_array(problems).override_failure_message("\n".join(problems)).is_empty()


func test_full_magnet_still_feels_the_wall() -> void:
	var problems: Array[String] = []
	var chance: float = WallModel.push_chance(_economy, _regular(), _full_magnet(), false)
	for sector: int in range(1, SECTORS.count() + 1):
		var result: WallModel.Result = _model.simulate(sector, _creep(sector), chance)
		if result.tension < TENSION[sector - 1].x:
			problems.append("S%d: tam mıknatısla gerilim %%%.1f, en az %%%.0f" % [
				sector, 100.0 * result.tension, 100.0 * TENSION[sector - 1].x])
	assert_array(problems).override_failure_message("\n".join(problems)).is_empty()


# --- Ölçünün kendisi: kötü örneği yakalıyor ---

## Eski kural (mıknatısın getirdiği Glimmer da iter) tam mıknatısla bandın altına düşer (ADR-104'ün
## ölçtüğü sorun); eski S5 sürünmesi (0,8) düzenli oyuncuyu bandın üstünde yakalar.
func test_metric_catches_the_old_balance() -> void:
	var old: float = WallModel.push_chance(_economy, _regular(), _full_magnet(), true)
	var new: float = WallModel.push_chance(_economy, _regular(), _full_magnet(), false)
	assert_float(old).is_greater(new)
	assert_float(_model.simulate(4, _creep(4), old).tension).is_less(TENSION[3].x)
	var slow: WallModel.Result = _model.simulate(5, 0.8, new)
	assert_float(slow.tension).is_greater(TENSION[4].y)
	assert_float(slow.caught).is_greater(MAX_CAUGHT[4])


func test_model_extremes() -> void:
	var still: WallModel.Result = _model.simulate(1, 0.0, 0.6)
	assert_float(still.tension).is_equal(0.0)
	assert_float(still.caught).is_equal(0.0)
	assert_float(_model.simulate(1, 10.0, 1.0).caught).is_equal(1.0)


func _creep(sector: int) -> float:
	return SECTORS.def_at(sector).wall_creep


func _regular() -> EconomyModel.Profile:
	for profile: EconomyModel.Profile in EconomyModel.profiles():
		if profile.id == "regular":
			return profile
	return null


func _full_magnet() -> RunLoadout:
	var levels: Dictionary[StringName, int] = {&"magnet": UPGRADES.get_def(&"magnet").max_level()}
	return RunLoadout.from_levels(UPGRADES, levels)
