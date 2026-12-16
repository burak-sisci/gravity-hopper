extends GdUnitTestSuite
## Günlük meydan okuma kalıcı ilerlemede (M7-03, GDD §10, §11, §17; karar D-04): yükseltmesiz yük,
## günün en iyisi (UTC, tur başladığı gün; gece yarısı turun ortasına düşse de), ardışık gün serisi
## ve yedinci günde açılan izi. Günlük tur normal rekoru, kontrol noktalarını ve sektör ilerlemesini
## değiştirmez; Glimmer kazancı normal tur gibi işler. Saat enjekte edilir (DailyChallenge.clock);
## testler geçici kayıtla çalışır (SaveManager.TEST_SAVE_DIR).

const TRAILS: TrailCatalog = preload("res://data/trails/trail_catalog.tres")
const STREAK_TRAIL: StringName = &"trail_daily_streak"
const GOLD: StringName = &"trail_gold"
const BASE_DAY: String = "2026-12-01"
const STREAK_GOAL: int = 7

var _now: int = 0
var _results: Array[RunResult] = []
var _recorded: Array[Array] = []
var _started: Array[Array] = []
var _unlocked: Array[StringName] = []
var _best_changes: Array[int] = []


func before_test() -> void:
	Progression.reset()
	GameManager.reset()
	_results.clear()
	_recorded.clear()
	_started.clear()
	_unlocked.clear()
	_best_changes.clear()
	_now = _at(0, 12)
	DailyChallenge.clock = func() -> int: return _now
	Events.run_ended.connect(_on_run_ended)
	Events.daily_result_recorded.connect(_on_daily_result_recorded)
	Events.daily_run_started.connect(_on_daily_run_started)
	Events.trail_unlocked.connect(_on_trail_unlocked)
	Events.best_height_changed.connect(_on_best_height_changed)


func after_test() -> void:
	Events.run_ended.disconnect(_on_run_ended)
	Events.daily_result_recorded.disconnect(_on_daily_result_recorded)
	Events.daily_run_started.disconnect(_on_daily_run_started)
	Events.trail_unlocked.disconnect(_on_trail_unlocked)
	Events.best_height_changed.disconnect(_on_best_height_changed)
	DailyChallenge.clock = Callable()
	GameManager.reset()
	Progression.reset()


## Yük: yükseltmeler en üst seviyedeyken bile günlük yük boş; kuşanılan iz kalır. Normal yük aynı
## kayıtta yükseltmeleri taşır (ölçü anlamsız kalmasın).
func test_loadout_has_no_upgrades_but_keeps_the_trail() -> void:
	for id: StringName in Progression.UPGRADES.ids():
		Progression.set_upgrade_level(id, Progression.UPGRADES.get_def(id).max_level())
	Progression.grant_trail(GOLD)
	Progression.equip_trail(GOLD)
	var normal: RunLoadout = Progression.loadout()
	assert_float(normal.magnet_m).is_greater(0.0)
	assert_bool(normal.start_shield).is_true()
	assert_int(normal.revives).is_equal(1)
	var daily: RunLoadout = Progression.loadout(true)
	assert_float(daily.magnet_m).is_equal(0.0)
	assert_float(daily.glimmer_boost).is_equal(0.0)
	assert_bool(daily.start_shield).is_false()
	assert_float(daily.shield_regen_m).is_equal(0.0)
	assert_float(daily.head_start_m).is_equal(0.0)
	assert_int(daily.revives).is_equal(0)
	assert_object(daily.trail).is_same(TRAILS.get_def(GOLD))
	assert_object(normal.trail).is_same(TRAILS.get_def(GOLD))


## Günün en iyisi: aynı gün en yüksek tur sayılır; yeni gün sıfırdan başlar.
func test_best_of_the_day_counts_and_a_new_day_resets_it() -> void:
	assert_int(Progression.daily.best_today()).is_equal(0)
	_daily_run(100)
	_daily_run(80)
	_daily_run(150)
	assert_array(_new_bests()).is_equal([true, false, true])
	assert_array(_daily_bests()).is_equal([100, 100, 150])
	assert_int(Progression.daily.best_today()).is_equal(150)
	assert_int(Progression.daily.best_for(BASE_DAY)).is_equal(150)
	_now = _at(1, 0, 0, 1)
	assert_int(Progression.daily.best_today()).is_equal(0)
	_daily_run(60)
	assert_array(_new_bests()).is_equal([true, false, true, true])
	assert_int(Progression.daily.best_today()).is_equal(60)
	assert_int(Progression.daily.best_for(BASE_DAY)).is_equal(0)


## Tur gece yarısına rastlarsa BAŞLADIĞI gün sayılır; yeni gün bundan etkilenmez.
func test_midnight_during_a_run_counts_for_the_start_day() -> void:
	_now = _at(0, 23, 59, 50)
	GameManager.begin_run(5, 1, Progression.loadout(true),
			DailyChallenge.key_of(DailyChallenge.today()))
	_now = _at(1, 0, 0, 10)
	Events.height_changed.emit(70)
	Events.player_died.emit(GameTypes.DeathCause.HAZARD)
	assert_str(_results[0].daily_date).is_equal(BASE_DAY)
	assert_int(Progression.daily.best_for(BASE_DAY)).is_equal(70)
	assert_int(Progression.daily.best_today()).is_equal(0)
	assert_int(Progression.daily.best_for(_key(1))).is_equal(0)
	assert_array(_recorded[0]).is_equal([BASE_DAY, 70, true, 1])
	# Seri de başlangıç gününden sayıldı: ertesi gün oynanırsa 2.
	_daily_run(10)
	assert_int(_results[1].daily_streak).is_equal(2)
	assert_str(_results[1].daily_date).is_equal(_key(1))


## Seri: üst üste günler artar, aynı gün tekrar saymaz, bir gün kaçınca 0 olur (sonraki oyun 1).
func test_streak_increments_and_resets_after_a_missed_day() -> void:
	assert_int(Progression.daily.streak()).is_equal(0)
	_daily_run(10)
	assert_int(Progression.daily.streak()).is_equal(1)
	_daily_run(20)
	assert_int(_results[1].daily_streak).is_equal(1)
	_now = _at(1, 9)
	_daily_run(5)
	assert_int(_results[2].daily_streak).is_equal(2)
	_now = _at(2, 9)
	_daily_run(5)
	assert_int(Progression.daily.streak()).is_equal(3)
	# Aynı gün üçüncü kez oynamak seriyi ne artırır ne düşürür.
	_daily_run(5)
	assert_int(_results.back().daily_streak).is_equal(3)
	assert_int(Progression.daily.recorded_streak()).is_equal(3)
	# Ertesi gün henüz oynanmadı: seri yaşıyor. Bir gün daha kaçınca bitiyor.
	_now = _at(3, 9)
	assert_int(Progression.daily.streak()).is_equal(3)
	_now = _at(4, 9)
	assert_int(Progression.daily.streak()).is_equal(0)
	_daily_run(5)
	assert_int(_results.back().daily_streak).is_equal(1)
	assert_int(Progression.daily.streak()).is_equal(1)
	assert_int(Progression.daily.recorded_streak()).is_equal(1)


## Yedi gün üst üste: tam yedinci günde iz açılır (altıda açılmaz), bir kez duyurulur; satılmaz.
func test_seven_consecutive_days_unlock_the_trail() -> void:
	assert_bool(Progression.owns_trail(STREAK_TRAIL)).is_false()
	assert_bool(Progression.can_buy_trail(STREAK_TRAIL)).is_false()
	for day: int in STREAK_GOAL - 1:
		_now = _at(day, 10)
		_daily_run(10)
		assert_bool(Progression.owns_trail(STREAK_TRAIL)).override_failure_message(
				"%d. günde iz erken açıldı" % (day + 1)).is_false()
	assert_array(_unlocked).is_empty()
	_now = _at(STREAK_GOAL - 1, 10)
	_daily_run(10)
	assert_int(_results.back().daily_streak).is_equal(STREAK_GOAL)
	assert_bool(Progression.owns_trail(STREAK_TRAIL)).is_true()
	assert_array(_unlocked).is_equal([STREAK_TRAIL])
	# Sekizinci gün tekrar duyurulmaz; iz kuşanılabilir ve kayıttan sonra da durur.
	_now = _at(STREAK_GOAL, 10)
	_daily_run(10)
	assert_array(_unlocked).is_equal([STREAK_TRAIL])
	assert_bool(Progression.equip_trail(STREAK_TRAIL)).is_true()
	Progression.reload()
	assert_bool(Progression.owns_trail(STREAK_TRAIL)).is_true()
	assert_str(String(Progression.equipped_trail())).is_equal(String(STREAK_TRAIL))


## Bir gün kaçırılırsa sayaç baştan: 6 gün + boşluk + 6 gün izi açmaz; boşluktan sonra 7 gün açar.
func test_a_missed_day_breaks_the_seven_day_requirement() -> void:
	for day: int in 6:
		_now = _at(day, 10)
		_daily_run(10)
	_now = _at(7, 10)
	_daily_run(10)
	assert_int(_results.back().daily_streak).is_equal(1)
	for day: int in range(8, 13):
		_now = _at(day, 10)
		_daily_run(10)
	assert_int(_results.back().daily_streak).is_equal(6)
	assert_bool(Progression.owns_trail(STREAK_TRAIL)).is_false()
	_now = _at(13, 10)
	_daily_run(10)
	assert_int(_results.back().daily_streak).is_equal(STREAK_GOAL)
	assert_bool(Progression.owns_trail(STREAK_TRAIL)).is_true()


## Günlük tur normal rekoru, kontrol noktalarını ve sektör ilerlemesini değiştirmez; normal tur
## sonra yine kendi kayıtlarını işler.
func test_daily_runs_leave_the_normal_records_untouched() -> void:
	Events.sector_entered.emit(2)
	Progression.select_start_sector(2)
	GameManager.begin_run(1, 2, RunLoadout.new())
	Events.height_changed.emit(500)
	Events.player_died.emit(GameTypes.DeathCause.HAZARD)
	assert_int(Progression.best_height_m).is_equal(500)
	assert_int(Progression.highest_sector).is_equal(2)
	_best_changes.clear()
	# Günlük tur S1'den başlar, S4'e varır ve 900 m çıkar.
	GameManager.begin_run(2, 1, Progression.loadout(true), BASE_DAY)
	Events.sector_entered.emit(2)
	Events.sector_entered.emit(3)
	Events.sector_entered.emit(4)
	Events.height_changed.emit(900)
	Events.player_died.emit(GameTypes.DeathCause.HAZARD)
	var daily: RunResult = _results.back()
	assert_bool(daily.is_daily()).is_true()
	assert_bool(daily.new_record).is_false()
	assert_int(Progression.best_height_m).is_equal(500)
	assert_int(Progression.highest_sector).is_equal(2)
	assert_int(Progression.start_sector).is_equal(2)
	# Normal rekor duyuruları yalnızca eski değeri tekrarlar (tur başı announce); yeni değer yok.
	for announced: int in _best_changes:
		assert_int(announced).is_equal(500)
	var saved: Dictionary = SaveManager.load_game()
	assert_int(saved["best_height_m"]).is_equal(500)
	assert_int(saved["highest_sector"]).is_equal(2)
	assert_int((saved["daily"] as Dictionary)["best_height_m"]).is_equal(900)
	# Günlükten sonraki normal tur normal kuralla işler: rekor ve sektör ilerler.
	GameManager.begin_run(3, 2, RunLoadout.new())
	Events.sector_entered.emit(3)
	Events.height_changed.emit(600)
	Events.player_died.emit(GameTypes.DeathCause.HAZARD)
	assert_bool(_results.back().new_record).is_true()
	assert_int(Progression.best_height_m).is_equal(600)
	assert_int(Progression.highest_sector).is_equal(3)
	assert_bool(_results.back().is_daily()).is_false()


## Günlük turda sektör girişi, tur bitmeden de kontrol noktası açmaz; bitince normal tur açar.
func test_checkpoints_do_not_unlock_during_a_daily_run() -> void:
	GameManager.begin_run(2, 1, Progression.loadout(true), BASE_DAY)
	Events.sector_entered.emit(5)
	assert_int(Progression.highest_sector).is_equal(1)
	GameManager.begin_run(3, 1, RunLoadout.new())
	Events.sector_entered.emit(2)
	assert_int(Progression.highest_sector).is_equal(2)


## Glimmer kazancı günlük turda normal turla aynı kurallarla işler (aynı olaylar, aynı kazanç).
func test_glimmer_earnings_follow_the_normal_rules() -> void:
	_play_events(Progression.loadout(), "")
	var normal: RunResult = _results.back()
	var wallet_normal: int = Progression.glimmers
	Progression.reset()
	GameManager.reset()
	_play_events(Progression.loadout(true), BASE_DAY)
	var daily: RunResult = _results.back()
	assert_int(daily.earned).is_equal(normal.earned)
	assert_int(daily.glimmers).is_equal(9)
	assert_int(Progression.glimmers).is_equal(wallet_normal)
	assert_int(Progression.glimmers).is_equal(daily.earned)


## Duyurular: günlük tur başlayınca (tarih, günün en iyisi, seri), bitince sonuç (tarih, yükseklik,
## günün en iyisi mi, seri) ve run_ended'den önce.
func test_events_announce_the_daily_run() -> void:
	_daily_run(120)
	assert_array(_started[0]).is_equal([BASE_DAY, 0, 0])
	assert_array(_recorded[0]).is_equal([BASE_DAY, 120, true, 1])
	_now = _at(1, 8)
	_daily_run(30)
	assert_array(_started[1]).is_equal([_key(1), 0, 1])
	assert_array(_recorded[1]).is_equal([_key(1), 30, true, 2])
	_daily_run(20)
	assert_array(_started[2]).is_equal([_key(1), 30, 2])
	assert_array(_recorded[2]).is_equal([_key(1), 20, false, 2])
	# Normal tur günlük duyuru yapmaz.
	GameManager.begin_run(9, 1, RunLoadout.new())
	Events.player_died.emit(GameTypes.DeathCause.HAZARD)
	assert_int(_started.size()).is_equal(3)
	assert_int(_recorded.size()).is_equal(3)


## Kalıcılık: yeniden açılışta günün en iyisi ve seri durur; yeni günde eski en iyi görünmez.
func test_daily_state_survives_a_restart() -> void:
	_daily_run(75)
	_now = _at(1, 7)
	_daily_run(40)
	Progression.reload()
	assert_int(Progression.daily.best_today()).is_equal(40)
	# Kayıtta yalnızca son günün en iyisi tutulur (yeni gün öncekini sıfırlar).
	assert_int(Progression.daily.best_for(BASE_DAY)).is_equal(0)
	assert_int(Progression.daily.streak()).is_equal(2)
	_now = _at(2, 7)
	assert_int(Progression.daily.best_today()).is_equal(0)
	assert_int(Progression.daily.streak()).is_equal(2)


## Eski kayıt (daily bölümünde yalnızca last_date ve best_height_m, seri alanları yok): açılır,
## seri alanları varsayılanla tamamlanır, eski en iyi korunur, ilk günlük tur seriyi 1 yapar.
func test_old_save_without_streak_fields_loads_with_defaults() -> void:
	var old: Dictionary[String, Variant] = SaveManager.default_data()
	old["daily"] = {"last_date": BASE_DAY, "best_height_m": 40}
	old["glimmers"] = 77
	SaveManager.save_game(old)
	Progression.reload()
	assert_int(Progression.glimmers).is_equal(77)
	assert_int(Progression.daily.best_for(BASE_DAY)).is_equal(40)
	assert_int(Progression.daily.recorded_streak()).is_equal(0)
	assert_int(Progression.daily.streak()).is_equal(0)
	_daily_run(15)
	assert_int(_results.back().daily_streak).is_equal(1)
	assert_int(Progression.daily.best_for(BASE_DAY)).is_equal(40)


## Saat geri alınırsa (eski tarihli tur) kayıtlı en iyi ve seri bozulmaz.
## Saat ileri alınıp geri dönülünce kayıttaki gelecek tarih ilerlemeyi dondurmaz: geri alınmış
## günün turu yeni doğru sayılır, seri 1'den başlar ve ertesi gün yine artar.
func test_clock_rolled_back_does_not_freeze_daily_progress() -> void:
	_now = _at(3, 10)
	_daily_run(100)
	_now = _at(1, 10)
	_daily_run(50)
	assert_int(Progression.daily.best_for(_key(1))).is_equal(50)
	assert_int(Progression.daily.best_for(_key(3))).is_equal(0)
	assert_int(Progression.daily.recorded_streak()).is_equal(1)
	assert_bool(_results.back().daily_new_best).is_true()
	_now = _at(2, 10)
	_daily_run(20)
	assert_int(Progression.daily.recorded_streak()).is_equal(2)
	assert_int(Progression.daily.best_today()).is_equal(20)


## Günlük turdan sonra ftue ve istatistikler normal turla aynı işler (kıl payı başarımı sayar).
func test_stats_and_first_run_flag_still_count() -> void:
	assert_bool(Progression.ftue_done).is_false()
	GameManager.begin_run(4, 1, Progression.loadout(true), BASE_DAY)
	Events.near_miss.emit(1, 1)
	Events.player_died.emit(GameTypes.DeathCause.HAZARD)
	assert_bool(Progression.ftue_done).is_true()
	var saved: Dictionary = SaveManager.load_game()
	assert_int((saved["stats"] as Dictionary)["runs"]).is_equal(1)
	assert_int((saved["stats"] as Dictionary)["near_misses"]).is_equal(1)


## Seri yıl ve ay sınırında, artık günde de kesilmez (gün sayısı tam sayıdır, takvime bağlı değil).
func test_streak_continues_across_month_year_and_leap_day_boundaries() -> void:
	for pair: Array in [["2026-12-31", "2027-01-01"], ["2028-02-28", "2028-02-29"],
			["2028-02-29", "2028-03-01"], ["2027-02-28", "2027-03-01"]]:
		Progression.reset()
		_results.clear()
		_now = _noon(String(pair[0]))
		_daily_run(10)
		_now = _noon(String(pair[1]))
		_daily_run(10)
		assert_int(_results[1].daily_streak).override_failure_message(
				"%s -> %s" % pair).is_equal(2)
	# Artık olmayan yılda 28 Şubat'tan 29'a gün yoktur: 1 Mart ardışıktır, 29 Şubat adlı gün değil.
	assert_int(DailyChallenge.day_from_key("2027-03-01") - DailyChallenge.day_from_key("2027-02-28")
			).is_equal(1)


## Duraklatılıp menüye dönülen günlük tur da biter ve günün kaydına işlenir (neden QUIT); sonraki
## normal tur günlük değildir (tarih sızmaz).
func test_quitting_a_daily_run_records_it_and_the_next_normal_run_is_not_daily() -> void:
	GameManager.begin_run(5, 1, Progression.loadout(true), BASE_DAY)
	Events.height_changed.emit(120)
	Events.pause_requested.emit()
	Events.menu_requested.emit()
	assert_int(_results.size()).is_equal(1)
	assert_bool(_results[0].is_daily()).is_true()
	assert_int(Progression.daily.best_for(BASE_DAY)).is_equal(120)
	assert_int(Progression.best_height_m).is_equal(0)
	GameManager.begin_run(6, 1, Progression.loadout())
	assert_bool(GameManager.is_daily_run()).is_false()
	Events.height_changed.emit(90)
	Events.player_died.emit(GameTypes.DeathCause.HAZARD)
	assert_bool(_results[1].is_daily()).is_false()
	assert_bool(_results[1].new_record).is_true()
	assert_int(Progression.daily.best_for(BASE_DAY)).is_equal(120)
	assert_int(_recorded.size()).is_equal(1)


## Aynı olay dizisiyle bir tur (günlükse daily_date ile) oynatır.
func _play_events(loadout: RunLoadout, daily_date: String) -> void:
	GameManager.begin_run(8, 1, loadout, daily_date)
	Events.height_changed.emit(300)
	Events.glimmer_collected.emit(4)
	Events.glimmer_collected.emit(5)
	Events.sector_entered.emit(2)
	Events.player_died.emit(GameTypes.DeathCause.HAZARD)


## Bugünün (enjekte saat) günlük turunu verilen yükseklikte oynatır.
func _daily_run(height_m: int) -> void:
	GameManager.begin_run(DailyChallenge.seed_for(DailyChallenge.today()), 1,
			Progression.loadout(true), DailyChallenge.key_of(DailyChallenge.today()))
	Events.height_changed.emit(height_m)
	Events.player_died.emit(GameTypes.DeathCause.HAZARD)


## BASE_DAY'den day_offset gün sonra, verilen saatte UTC Unix saniyesi.
func _at(day_offset: int, hour: int, minute: int = 0, second: int = 0) -> int:
	var base: int = DailyChallenge.day_from_key(BASE_DAY) * DailyChallenge.SECONDS_PER_DAY
	return base + day_offset * DailyChallenge.SECONDS_PER_DAY + hour * 3600 + minute * 60 + second


## Verilen tarih anahtarının UTC öğle vakti (Unix saniyesi).
func _noon(key: String) -> int:
	return DailyChallenge.day_from_key(key) * DailyChallenge.SECONDS_PER_DAY + 12 * 3600


func _key(day_offset: int) -> String:
	return DailyChallenge.key_of(DailyChallenge.day_from_key(BASE_DAY) + day_offset)


func _new_bests() -> Array[bool]:
	var out: Array[bool] = []
	for result: RunResult in _results:
		out.append(result.daily_new_best)
	return out


func _daily_bests() -> Array[int]:
	var out: Array[int] = []
	for result: RunResult in _results:
		out.append(result.daily_best_m)
	return out


func _on_run_ended(result: RunResult) -> void:
	_results.append(result)


func _on_daily_result_recorded(date_key: String, height_m: int, is_today_best: bool,
		streak_days: int) -> void:
	_recorded.append([date_key, height_m, is_today_best, streak_days])


func _on_daily_run_started(date_key: String, best_today_m: int, streak_days: int) -> void:
	_started.append([date_key, best_today_m, streak_days])


func _on_trail_unlocked(id: StringName) -> void:
	_unlocked.append(id)


func _on_best_height_changed(meters: int) -> void:
	_best_changes.append(meters)
