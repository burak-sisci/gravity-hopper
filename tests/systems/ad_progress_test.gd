extends GdUnitTestSuite
## Reklamların kalıcı durumu (M7-05): son turların kazancı (en çok 5, en yeni sonda) ve bugünkü
## seri reklamı sayısı (UTC gün, gece yarısında sıfırlanır). Kayıt şemasına eski kayıtlardan geçiş:
## "ads" bölümü olmayan kayıt açılır, bozuk alanlar düşer.

const BASE_DAY: int = 20800
const SECONDS_PER_DAY: int = 86400

var _now: int = 0


func before_test() -> void:
	_now = BASE_DAY * SECONDS_PER_DAY + 12 * 3600
	DailyChallenge.clock = func() -> int: return _now


func after_test() -> void:
	DailyChallenge.clock = Callable()


func test_recent_earned_keeps_the_last_runs_newest_last() -> void:
	var progress: AdProgress = AdProgress.new(_blank())
	for earned: int in [10, 20, 30, 40, 50, 60, 70]:
		progress.record_run(earned, 5)
	assert_array(progress.recent_earned(5)).is_equal([30, 40, 50, 60, 70])
	assert_array(progress.recent_earned(2)).is_equal([60, 70])
	assert_array(progress.recent_earned(99)).is_equal([30, 40, 50, 60, 70])


func test_streak_counter_resets_at_utc_midnight() -> void:
	var progress: AdProgress = AdProgress.new(_blank())
	assert_int(progress.streak_ads_today()).is_equal(0)
	for index: int in 3:
		progress.record_streak_ad()
	assert_int(progress.streak_ads_today()).is_equal(3)
	# Gece yarısına bir saniye kala hâlâ aynı gün; gece yarısında yeni gün.
	_now = (BASE_DAY + 1) * SECONDS_PER_DAY - 1
	assert_int(progress.streak_ads_today()).is_equal(3)
	_now = (BASE_DAY + 1) * SECONDS_PER_DAY
	assert_int(progress.streak_ads_today()).is_equal(0)
	progress.record_streak_ad()
	assert_int(progress.streak_ads_today()).is_equal(1)


func test_old_saves_without_the_ads_section_load() -> void:
	var old: Dictionary = SaveManager.default_data()
	old.erase("ads")
	var loaded: Dictionary = SaveManager.conform(old, SaveManager.default_data())
	assert_dict(loaded["ads"]).is_equal({"recent_earned": [], "streak_day": "", "streak_count": 0})
	var progress: AdProgress = AdProgress.new(loaded["ads"])
	assert_array(progress.recent_earned(5)).is_empty()
	assert_int(progress.streak_ads_today()).is_equal(0)


func test_corrupt_values_are_dropped() -> void:
	var broken: Dictionary = {"recent_earned": [40, "x", null, 60.0, -9, {}],
			"streak_day": 5, "streak_count": "y"}
	var loaded: Dictionary = SaveManager.conform({"ads": broken}, {"ads": {
			"recent_earned": [], "streak_day": "", "streak_count": 0}})
	var progress: AdProgress = AdProgress.new(loaded["ads"])
	# Sayı olmayan öğeler düşer, eksi değer 0'a çekilir; bozuk gün ve sayaç varsayılana döner.
	assert_array(progress.recent_earned(10)).is_equal([40, 60, 0])
	assert_int(progress.streak_ads_today()).is_equal(0)


func _blank() -> Dictionary:
	return {"recent_earned": [], "streak_day": "", "streak_count": 0}


func test_old_save_seeds_history_with_lifetime_average() -> void:
	# M7-05 öncesi kayıt: liste boş ama turlar var → ortalama tek değer olarak girer.
	var data: Dictionary = {"recent_earned": [], "streak_day": "", "streak_count": 0}
	var progress: AdProgress = AdProgress.new(data)
	progress.seed_if_empty(5000, 40)
	assert_array(progress.recent_earned(5)).is_equal([125])
	# Doluysa dokunmaz; tur yoksa eklemez.
	progress.seed_if_empty(9000, 10)
	assert_array(progress.recent_earned(5)).is_equal([125])
	var fresh: AdProgress = AdProgress.new({"recent_earned": [], "streak_day": "", "streak_count": 0})
	fresh.seed_if_empty(0, 0)
	assert_array(fresh.recent_earned(5)).is_empty()
