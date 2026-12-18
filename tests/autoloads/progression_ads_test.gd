extends GdUnitTestSuite
## Reklamların kalıcı ilerlemesi (M7-05, GDD §21): biten turun kazancı seri tabanı için listeye
## girer (reklam bonusu hariç, son 5 tur); tur sonu ×2 ve seri ödülü cüzdana yazılır, istatistiğe
## işlenir ve hemen kaydedilir; ×2 tur başına bir kez. Eski kayıtlar ("ads" bölümü yok) açılır.
## Testler geçici kayıtla çalışır (SaveManager.TEST_SAVE_DIR).

const BASE_DAY: int = 20800
const SECONDS_PER_DAY: int = 86400

var _now: int = 0


func before_test() -> void:
	_now = BASE_DAY * SECONDS_PER_DAY + 12 * 3600
	DailyChallenge.clock = func() -> int: return _now
	Progression.reset()
	GameManager.reset()


func after_test() -> void:
	DailyChallenge.clock = Callable()
	GameManager.reset()
	Progression.reset()


func test_finished_runs_feed_the_streak_base_without_the_ad_bonus() -> void:
	var earned: Array[int] = []
	for index: int in 7:
		var result: RunResult = _finish(10 * (index + 1))
		earned.append(result.earned)
	# Yalnızca son 5 tur, en yeni sonda.
	assert_array(Progression.ads.recent_earned(10)).is_equal(earned.slice(2))
	assert_array(_saved_recent()).is_equal(earned.slice(2))
	# Reklamla ikiye katlanan tur listeye bonusuyla girmez: T, oyuncunun kendi kazancından.
	var last: RunResult = _finish(50)
	Progression.apply_ad_double(last)
	var recent: Array[int] = Progression.ads.recent_earned(5)
	assert_int(recent[recent.size() - 1]).is_equal(last.earned)
	assert_int(last.total_earned()).is_equal(last.earned * 2)


func test_double_adds_the_earnings_to_wallet_stats_and_save() -> void:
	var result: RunResult = _finish(40)
	var wallet: int = Progression.glimmers
	var earned_stat: int = _saved_stat("glimmers_earned")
	assert_int(wallet).is_equal(result.earned)
	assert_int(Progression.apply_ad_double(result)).is_equal(result.earned)
	assert_int(Progression.glimmers).is_equal(wallet + result.earned)
	assert_int(_saved_stat("glimmers_earned")).is_equal(earned_stat + result.earned)
	Progression.reload()
	assert_int(Progression.glimmers).is_equal(wallet + result.earned)
	# İkinci kez katlanamaz; kazancı olmayan tur katlanamaz.
	assert_int(Progression.apply_ad_double(result)).is_equal(0)
	assert_int(Progression.glimmers).is_equal(wallet + result.earned)
	var empty: RunResult = _finish(0)
	assert_int(empty.earned).is_equal(0)
	assert_int(Progression.apply_ad_double(empty)).is_equal(0)
	assert_bool(empty.ad_doubled).is_false()


func test_the_streak_reward_is_paid_counted_and_saved() -> void:
	Progression.pay_streak_reward(14)
	Progression.pay_streak_reward(28)
	assert_int(Progression.glimmers).is_equal(42)
	assert_int(Progression.ads.streak_ads_today()).is_equal(2)
	Progression.reload()
	assert_int(Progression.glimmers).is_equal(42)
	assert_int(Progression.ads.streak_ads_today()).is_equal(2)
	assert_int(_saved_stat("glimmers_earned")).is_equal(42)
	# Ertesi gün sayaç sıfırdan başlar, cüzdan kalır.
	_now += SECONDS_PER_DAY
	assert_int(Progression.ads.streak_ads_today()).is_equal(0)
	assert_int(Progression.glimmers).is_equal(42)


## "ads" bölümü olmayan eski kayıt açılır, varsayılanla tamamlanır; sonraki kayıt bölümü yazar.
func test_an_old_save_without_the_ads_section_loads() -> void:
	Progression.add_glimmers(123)
	Progression.save()
	var data: Dictionary[String, Variant] = SaveManager.load_game()
	data.erase("ads")
	assert_bool(SaveManager.save_game(data)).is_true()
	Progression.reload()
	assert_int(Progression.glimmers).is_equal(123)
	assert_array(Progression.ads.recent_earned(5)).is_empty()
	assert_int(Progression.ads.streak_ads_today()).is_equal(0)
	_finish(10)
	assert_int(_saved_recent().size()).is_equal(1)


func _finish(glimmers: int) -> RunResult:
	var result: RunResult = RunResult.new()
	result.glimmers = glimmers
	Progression.finish_run(result)
	return result


func _saved_recent() -> Array[int]:
	var saved: Dictionary = SaveManager.load_game()["ads"]
	var list: Array[int] = []
	for value: Variant in saved["recent_earned"] as Array:
		list.append(int(value))
	return list


func _saved_stat(key: String) -> int:
	return int((SaveManager.load_game()["stats"] as Dictionary)[key])
