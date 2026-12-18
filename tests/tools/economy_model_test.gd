extends GdUnitTestSuite
## Ekonomi temposu (M4-14, GDD §9.3, architecture.md §13.1; ölçülebilir doğrulama, ADR-076):
## oyunun gerçek ayarı, parça kütüphanesi ve fiyatlarıyla benzetilen düzenli oyuncu GDD'nin tempo
## hedeflerinde kalır. Fiyat, Glimmer değeri, sektör bonusu ya da parçalardaki Glimmer'lar
## değişip tempo bozulursa bu test düşer. Bantlar GDD §9.3'ten; "yaklaşık 2 hafta" ± 2 gün.

const LIBRARY: ChunkLibrary = preload("res://data/chunks/chunk_library.tres")
const SECTORS: SectorCatalog = preload("res://data/sectors/sector_catalog.tres")
const MUSIC: MusicCatalog = preload("res://data/music/music_catalog.tres")
const UPGRADES: UpgradeCatalog = preload("res://data/upgrades/upgrade_catalog.tres")
## Benzetimin boyu: rapordan (200 × 48) küçük ama ortanca kararlı (seçilen değerlerde rapor ile
## en çok 1 tur / 1 gün / %10 fark).
const PLAYERS: int = 60
const SEEDS: int = 12
const FIRST_PLAYER_SEED: int = 1
## GDD §9.3 tempo hedefleri.
const FIRST_UPGRADE_RUNS: Vector2 = Vector2(2.0, 3.0)
const EARLY_EARNED: Vector2 = Vector2(30.0, 60.0)
const MID_EARNED: Vector2 = Vector2(100.0, 200.0)
const ALL_UPGRADES_DAYS: Vector2 = Vector2(12.0, 16.0)
## Yükseltmelerin toplamı "≈ 26.000" (± %10; GDD §9.3, M4-16).
const TOTAL_COST: Vector2i = Vector2i(23400, 28600)
## Reklam serisi (M7-05, GDD §21): bir günün en çok kazancı 111 × T ≈ 5,5 tur ve düzenli oyuncunun
## günlük kazancının ≈ %30'u. Bantlar yuvarlamayı (T tam sayıdır) ve ortanca oynaklığını kapsar.
const STREAK_DAY_RUNS: Vector2 = Vector2(5.0, 6.1)
const STREAK_DAY_SHARE: Vector2 = Vector2(0.22, 0.38)
## 10 reklamlık günlük serinin katsayısı: 1 + 2 + 4 + 8 + 16 + 5 × 16.
const STREAK_DAY_FACTOR: int = 111
## Reklam izleyen oyuncunun bütün yükseltmeleri alma günü, düzenli oyuncununkine oranı. Üst sınır
## "düzenli oyuncudan hızlı" (en az %5 kazanç). Alt sınır, reklamın en çok verebileceği hızlanma:
## düzenli gelir + günlük seri (%30, GDD §21) + her ikinci turda ×2 (tur gelirinin %50'si) =
## 1,8 kat; reklam süresi oyun süresinden düşse bile gün sayısı 1 / 1,8 = 0,56'nın altına inemez.
const AD_SPEED_RATIO: Vector2 = Vector2(0.56, 0.95)
## Reklamlı dirilişi olan oyuncuda reklam gelirinin payı sınırı: hiçbir aşamada oyunun asıl
## kaynağı olmamalı (oyuncu oynayarak kazanır): reklam payı < %70 (ölçülen ≈ %59).
const AD_SHARE_MAX: float = 0.7


func test_regular_player_meets_the_pace_targets() -> void:
	var model: EconomyModel = EconomyModel.new(LIBRARY, SECTORS, MUSIC, Earnings.tuning, UPGRADES)
	model.sample_maps(self, SEEDS)
	var regular: EconomyModel.Profile = _profile("regular")
	var summary: EconomyModel.Summary = model.summarize(regular, PLAYERS, FIRST_PLAYER_SEED)
	_assert_within("ilk yükseltme (tur)", summary.first_upgrade_run, FIRST_UPGRADE_RUNS)
	_assert_within("1. gün kazanç / tur", summary.early_earned, EARLY_EARNED)
	_assert_within("6.–8. gün kazanç / tur", summary.mid_earned, MID_EARNED)
	_assert_within("bütün yükseltmeler (gün)", summary.all_upgrades_day, ALL_UPGRADES_DAYS)
	assert_int(summary.finished).override_failure_message("bitiren %d / %d" % [
		summary.finished, PLAYERS]).is_equal(PLAYERS)


## Reklam izleyen oyuncu (M7-05): düzenli oyuncudan hızlı ama GDD §21'in verdiği toplamla sınırlı.
## Kayıt bantları derlenen sayılarla ADR-126 ve GDD §21'e yazılır.
func test_ad_watcher_is_faster_than_regular_within_the_band() -> void:
	var model: EconomyModel = EconomyModel.new(LIBRARY, SECTORS, MUSIC, Earnings.tuning, UPGRADES)
	model.sample_maps(self, SEEDS)
	var regular: EconomyModel.Summary = model.summarize(_profile("regular"), PLAYERS,
			FIRST_PLAYER_SEED)
	var watcher: EconomyModel.Summary = model.summarize(EconomyModel.ad_watcher(), PLAYERS,
			FIRST_PLAYER_SEED)
	assert_int(watcher.finished).override_failure_message("bitiren %d / %d" % [
		watcher.finished, PLAYERS]).is_equal(PLAYERS)
	var ratio: float = watcher.all_upgrades_day / regular.all_upgrades_day
	assert_float(ratio).override_failure_message(
			"hız oranı %.2f (reklamlı %.0f gün, düzenli %.0f gün), hedef %.2f–%.2f" % [
			ratio, watcher.all_upgrades_day, regular.all_upgrades_day, AD_SPEED_RATIO.x,
			AD_SPEED_RATIO.y]).is_between(AD_SPEED_RATIO.x, AD_SPEED_RATIO.y)
	assert_float(watcher.ad_share).override_failure_message("reklam payı %.2f" % watcher.ad_share) \
			.is_between(0.1, AD_SHARE_MAX)
	# Reklamla diriliş gerçekten kullanılıyor (ve tur başına en çok bir).
	assert_float(watcher.ad_revives_per_run).is_between(0.05, 1.0)
	# Reklam izlemek ek süre yaratmaz: günde oynanan tur düzenli oyuncudan az.
	assert_float(watcher.runs_per_day).is_less(regular.runs_per_day)


## GDD §21: bir günün seri kazancı 111 × T ≈ 5,5 tur ve düzenli oyuncunun günlük kazancının ≈ %30'u
## (T = orta aşama tur kazancının %5'i, oyundaki AdStreak hesabıyla).
func test_streak_day_matches_gdd_numbers() -> void:
	var model: EconomyModel = EconomyModel.new(LIBRARY, SECTORS, MUSIC, Earnings.tuning, UPGRADES)
	model.sample_maps(self, SEEDS)
	var regular: EconomyModel.Summary = model.summarize(_profile("regular"), PLAYERS,
			FIRST_PLAYER_SEED)
	var tuning: TuningConfig = Earnings.tuning
	var base: int = AdStreak.base_reward([roundi(regular.mid_earned)] as Array[int], tuning)
	var day_max: int = AdStreak.total_reward(tuning.ad_streak_daily_limit, base, tuning)
	assert_int(day_max).is_equal(STREAK_DAY_FACTOR * base)
	var runs: float = float(day_max) / regular.mid_earned
	assert_float(runs).override_failure_message("seri günü %.2f tur" % runs).is_between(
			STREAK_DAY_RUNS.x, STREAK_DAY_RUNS.y)
	var share: float = day_max / (regular.mid_earned * regular.runs_per_day)
	assert_float(share).override_failure_message("seri / günlük kazanç %.2f" % share) \
			.is_between(STREAK_DAY_SHARE.x, STREAK_DAY_SHARE.y)


## Reklam izleyen oyuncunun modeli: reklamlı dirilişi tur başına bir kez ve yalnızca İkinci Şans
## bittikten sonra kullanır; kullanılan reklam turun süresine eklenir.
func test_ad_watcher_revives_once_per_run_and_pays_the_ad_time() -> void:
	var model: EconomyModel = EconomyModel.new(LIBRARY, SECTORS, MUSIC, Earnings.tuning, UPGRADES)
	model.sample_maps(self, SEEDS)
	var watcher: EconomyModel.Profile = EconomyModel.ad_watcher()
	var plain: EconomyModel.Profile = _profile("regular")
	var rng_a: RandomNumberGenerator = RandomNumberGenerator.new()
	var rng_b: RandomNumberGenerator = RandomNumberGenerator.new()
	var used: int = 0
	for index: int in 40:
		rng_a.seed = index + 1
		rng_b.seed = index + 1
		var map: EconomyModel.MapSample = model.maps(1)[index % SEEDS]
		var with_ad: EconomyModel.RunOutcome = model.simulate_run(map, 0.0, RunLoadout.new(),
				watcher, rng_a)
		var without: EconomyModel.RunOutcome = model.simulate_run(map, 0.0, RunLoadout.new(),
				plain, rng_b)
		assert_int(with_ad.ad_revives).is_between(0, 1)
		assert_int(without.ad_revives).is_equal(0)
		# Reklamlı diriliş turu uzatır ya da aynı bırakır; yüksekliği asla azaltmaz.
		assert_float(with_ad.height).is_greater_equal(without.height)
		if with_ad.ad_revives == 1:
			used += 1
	assert_int(used).override_failure_message("reklamlı diriliş %d / 40" % used).is_greater(0)


func test_upgrade_total_is_about_26000() -> void:
	var model: EconomyModel = EconomyModel.new(LIBRARY, SECTORS, MUSIC, Earnings.tuning, UPGRADES)
	assert_int(model.total_upgrade_cost()).is_between(TOTAL_COST.x, TOTAL_COST.y)


## Oyuncu modelinin kendi sınaması: ölüm şansı zorlukla artar, beceriyle azalır, tavanı aşmaz.
func test_death_chance_follows_difficulty_and_skill() -> void:
	var at_skill: float = EconomyModel.death_chance(3.0, 3.0)
	assert_float(at_skill).is_equal_approx(EconomyModel.DEATH_AT_SKILL, 0.0001)
	assert_float(EconomyModel.death_chance(4.0, 3.0)).is_greater(at_skill)
	assert_float(EconomyModel.death_chance(3.0, 4.0)).is_less(at_skill)
	assert_float(EconomyModel.death_chance(20.0, 0.0)).is_equal(EconomyModel.MAX_DEATH)


func _profile(id: String) -> EconomyModel.Profile:
	for profile: EconomyModel.Profile in EconomyModel.profiles():
		if profile.id == id:
			return profile
	return null


func _assert_within(what: String, value: float, band: Vector2) -> void:
	assert_float(value).override_failure_message("%s %.1f, hedef %.0f–%.0f" % [
		what, value, band.x, band.y]).is_between(band.x, band.y)
