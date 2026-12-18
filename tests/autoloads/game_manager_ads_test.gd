extends GdUnitTestSuite
## Reklamlı diriliş ve tur sonu ×2 (M7-05, GDD §7, §21): İkinci Şans hakkı yokken (ya da
## harcandıktan sonra) tur başına bir kez, yalnızca hazır reklam varken reklamla diriliş teklif
## edilir. Ödül diriltir; erken kapanış, dolum yok ve hata turu normal bitirir. Tur sonu ×2 tur
## başına bir kez, ödülde kazancı ikiye katlar ve hemen kaydeder. Günlük turlarda aynı kural.
## Sahte arka uç ve geçici kayıtla; gerçek ağ yok.

const FREE_OFFER: int = 0
const AD_OFFER: int = 1

var _fake: FakeAdBackend
var _offers: Array[Vector2i] = []
var _results: Array[RunResult] = []
var _revived: int = 0
var _doubled: Array[int] = []


func before_test() -> void:
	Progression.reset()
	GameManager.reset()
	_offers.clear()
	_results.clear()
	_doubled.clear()
	_revived = 0
	_fake = FakeAdBackend.new()
	AdService.use_backend(_fake)
	Events.revive_offered.connect(_on_revive_offered)
	Events.ad_revive_offered.connect(_on_ad_revive_offered)
	Events.player_revived.connect(_on_player_revived)
	Events.run_ended.connect(_on_run_ended)
	Events.earnings_doubled.connect(_on_earnings_doubled)


func after_test() -> void:
	Events.revive_offered.disconnect(_on_revive_offered)
	Events.ad_revive_offered.disconnect(_on_ad_revive_offered)
	Events.player_revived.disconnect(_on_player_revived)
	Events.run_ended.disconnect(_on_run_ended)
	Events.earnings_doubled.disconnect(_on_earnings_doubled)
	AdService.use_backend(null)
	AudioServer.set_bus_mute(AudioServer.get_bus_index(AudioManager.MASTER_BUS), false)
	GameManager.reset()
	Progression.reset()


func test_without_a_second_chance_the_death_offers_an_ad_revive() -> void:
	GameManager.begin_run(1, 1, RunLoadout.new())
	Events.height_changed.emit(120)
	Events.player_died.emit(GameTypes.DeathCause.HAZARD)
	assert_array(_offers).is_equal([Vector2i(AD_OFFER, 120)])
	assert_bool(GameManager.is_ad_revive_offered()).is_true()
	assert_bool(GameManager.is_revive_offered()).is_true()
	assert_int(GameManager.state).is_equal(GameTypes.AppState.RESULTS)
	assert_array(_results).is_empty()
	# Teklif açıkken tur bitmedi: Glimmer henüz cüzdana girmedi.
	assert_int(Progression.glimmers).is_equal(0)


func test_a_rewarded_ad_revives_the_run_and_only_once() -> void:
	GameManager.begin_run(2, 1, RunLoadout.new())
	Events.glimmer_collected.emit(7)
	Events.player_died.emit(GameTypes.DeathCause.WALL)
	Events.ad_revive_requested.emit()
	assert_int(_revived).is_equal(1)
	assert_int(GameManager.state).is_equal(GameTypes.AppState.RUNNING)
	assert_bool(GameManager.is_ad_revive_offered()).is_false()
	assert_array(_results).is_empty()
	# İkinci ölümde ikinci reklamlı diriliş yok: tur biter, kazanç cüzdana girer.
	Events.player_died.emit(GameTypes.DeathCause.HAZARD)
	assert_int(_offers.size()).is_equal(1)
	assert_int(_results.size()).is_equal(1)
	assert_int(Progression.glimmers).is_equal(7)
	assert_int(_fake.show_count).is_equal(1)


func test_closing_early_ends_the_run_normally() -> void:
	_fake.show_script = FakeAdBackend.ShowScript.CLOSE_EARLY
	GameManager.begin_run(3, 1, RunLoadout.new())
	Events.glimmer_collected.emit(5)
	Events.player_died.emit(GameTypes.DeathCause.HAZARD)
	Events.ad_revive_requested.emit()
	assert_int(_revived).is_equal(0)
	assert_int(_results.size()).is_equal(1)
	assert_int(Progression.glimmers).is_equal(5)
	assert_bool(GameManager.is_ad_revive_offered()).is_false()
	assert_int(GameManager.state).is_equal(GameTypes.AppState.RESULTS)


func test_a_show_error_ends_the_run_normally() -> void:
	_fake.show_script = FakeAdBackend.ShowScript.SHOW_ERROR
	GameManager.begin_run(4, 1, RunLoadout.new())
	Events.player_died.emit(GameTypes.DeathCause.HAZARD)
	Events.ad_revive_requested.emit()
	assert_int(_revived).is_equal(0)
	assert_int(_results.size()).is_equal(1)


## Hazır reklam yoksa (dolum yok) ölümde teklif yok, tur hemen biter; Vazgeç de turu bitirir.
func test_no_ready_ad_means_no_offer() -> void:
	AdService.use_backend(null)
	_fake = FakeAdBackend.new()
	_fake.load_ok = false
	AdService.use_backend(_fake)
	GameManager.begin_run(5, 1, RunLoadout.new())
	Events.player_died.emit(GameTypes.DeathCause.HAZARD)
	assert_array(_offers).is_empty()
	assert_int(_results.size()).is_equal(1)


func test_giving_up_ends_the_run_and_keeps_the_earnings() -> void:
	GameManager.begin_run(6, 1, RunLoadout.new())
	Events.glimmer_collected.emit(9)
	Events.player_died.emit(GameTypes.DeathCause.HAZARD)
	Events.revive_declined.emit()
	assert_int(_results.size()).is_equal(1)
	assert_int(Progression.glimmers).is_equal(9)
	assert_int(_fake.show_count).is_equal(0)
	assert_bool(GameManager.is_ad_revive_offered()).is_false()


## İkinci Şans hakkı varken önce ücretsiz teklif gelir (reklam değil); hak harcanınca sonraki
## ölümde reklamlı teklif gelir; ondan sonra tur biter. Ücretsiz Dirilt niyeti reklamlı teklifi
## diriltmez.
func test_the_second_chance_comes_first_then_the_ad_revive() -> void:
	var loadout: RunLoadout = RunLoadout.new()
	loadout.revives = 1
	GameManager.begin_run(7, 1, loadout)
	Events.player_died.emit(GameTypes.DeathCause.HAZARD)
	assert_array(_offers).is_equal([Vector2i(FREE_OFFER, 0)])
	assert_bool(GameManager.is_ad_revive_offered()).is_false()
	Events.ad_revive_requested.emit()
	assert_int(_fake.show_count).is_equal(0)
	Events.revive_requested.emit()
	assert_int(_revived).is_equal(1)
	Events.player_died.emit(GameTypes.DeathCause.HAZARD)
	assert_array(_offers).is_equal([Vector2i(FREE_OFFER, 0), Vector2i(AD_OFFER, 0)])
	# Reklamlı tekliften ücretsiz Dirilt niyetiyle dirilinmez.
	Events.revive_requested.emit()
	assert_int(_revived).is_equal(1)
	assert_int(GameManager.state).is_equal(GameTypes.AppState.RESULTS)
	Events.ad_revive_requested.emit()
	assert_int(_revived).is_equal(2)
	Events.player_died.emit(GameTypes.DeathCause.HAZARD)
	assert_int(_results.size()).is_equal(1)
	assert_int(_offers.size()).is_equal(2)


## Yeni tur başlayınca ya da menüye dönülünce açık reklamlı teklif turu bitirir (kazanç kaybolmaz)
## ve sonraki turda hak yeniden tanınır.
func test_a_pending_ad_offer_ends_the_run_on_menu_or_a_new_run() -> void:
	GameManager.begin_run(8, 1, RunLoadout.new())
	Events.glimmer_collected.emit(4)
	Events.player_died.emit(GameTypes.DeathCause.HAZARD)
	Events.menu_requested.emit()
	assert_int(_results.size()).is_equal(1)
	assert_int(Progression.glimmers).is_equal(4)
	GameManager.begin_run(9, 1, RunLoadout.new())
	Events.player_died.emit(GameTypes.DeathCause.HAZARD)
	assert_int(_offers.size()).is_equal(2)


func test_daily_runs_follow_the_same_rule() -> void:
	GameManager.begin_run(10, 1, RunLoadout.new(), "2026-12-15")
	Events.player_died.emit(GameTypes.DeathCause.HAZARD)
	assert_array(_offers).is_equal([Vector2i(AD_OFFER, 0)])
	Events.ad_revive_requested.emit()
	assert_int(_revived).is_equal(1)
	assert_bool(GameManager.is_daily_run()).is_true()
	Events.player_died.emit(GameTypes.DeathCause.HAZARD)
	assert_int(_results.size()).is_equal(1)
	assert_bool(_results[0].is_daily()).is_true()


func test_a_revive_ad_request_without_an_offer_does_nothing() -> void:
	GameManager.begin_run(11, 1, RunLoadout.new())
	Events.ad_revive_requested.emit()
	assert_int(_fake.show_count).is_equal(0)
	assert_int(_revived).is_equal(0)


## Tur sonu ×2: ödülde kazanç bir kez daha cüzdana girer, hemen kaydedilir; tur başına bir kez.
func test_a_rewarded_double_adds_the_earnings_once_and_saves() -> void:
	_end_run_with(30)
	var result: RunResult = _results[0]
	var earned: int = result.earned
	assert_int(earned).is_greater(0)
	assert_int(Progression.glimmers).is_equal(earned)
	assert_bool(GameManager.can_double_earnings()).is_true()
	Events.ad_double_requested.emit()
	assert_array(_doubled).is_equal([earned])
	assert_int(Progression.glimmers).is_equal(earned * 2)
	assert_bool(result.ad_doubled).is_true()
	assert_int(result.ad_bonus).is_equal(earned)
	assert_int(result.total_earned()).is_equal(earned * 2)
	# Hemen kaydedildi.
	Progression.reload()
	assert_int(Progression.glimmers).is_equal(earned * 2)
	# Tur başına bir kez: ikinci istek reklam göstermez.
	var shows: int = _fake.show_count
	assert_bool(GameManager.can_double_earnings()).is_false()
	Events.ad_double_requested.emit()
	assert_int(_fake.show_count).is_equal(shows)
	assert_int(Progression.glimmers).is_equal(earned * 2)


func test_the_double_ad_closed_early_or_failed_gives_nothing() -> void:
	_end_run_with(30)
	var earned: int = _results[0].earned
	_fake.show_script = FakeAdBackend.ShowScript.CLOSE_EARLY
	Events.ad_double_requested.emit()
	_fake.show_script = FakeAdBackend.ShowScript.SHOW_ERROR
	Events.ad_double_requested.emit()
	assert_int(Progression.glimmers).is_equal(earned)
	assert_array(_doubled).is_empty()
	# Sonra yine denenebilir (hak harcanmadı).
	_fake.show_script = FakeAdBackend.ShowScript.REWARD
	Events.ad_double_requested.emit()
	assert_int(Progression.glimmers).is_equal(earned * 2)


func test_nothing_to_double_when_the_run_earned_nothing() -> void:
	_end_run_with(0)
	assert_int(_results[0].earned).is_equal(0)
	assert_bool(GameManager.can_double_earnings()).is_false()
	Events.ad_double_requested.emit()
	assert_int(_fake.show_count).is_equal(0)


## Çift sayım yok: ×2 son turun sonucuna yazılır, sonraki turun sonucu yeniden ikiye katlanabilir.
func test_each_run_can_be_doubled_once() -> void:
	_end_run_with(10)
	Events.ad_double_requested.emit()
	var after_first: int = Progression.glimmers
	_end_run_with(20)
	assert_bool(GameManager.can_double_earnings()).is_true()
	Events.ad_double_requested.emit()
	assert_int(Progression.glimmers).is_equal(after_first + _results[1].earned * 2)
	assert_array(_doubled).is_equal([_results[0].earned, _results[1].earned])


## Reklamsız cihazda (hiç arka uç) hiçbir şey değişmez: ölüm eski gibi turu bitirir, ×2 yok.
func test_without_ads_nothing_is_offered() -> void:
	AdService.use_backend(null)
	GameManager.begin_run(12, 1, RunLoadout.new())
	Events.glimmer_collected.emit(3)
	Events.player_died.emit(GameTypes.DeathCause.HAZARD)
	assert_array(_offers).is_empty()
	assert_int(_results.size()).is_equal(1)
	Events.ad_double_requested.emit()
	assert_int(Progression.glimmers).is_equal(3)


## Tur biter, ×2 için reklamlı dirilişi geçer: sonuç ekranındaki akışı kuran yardımcı.
func _end_run_with(glimmers: int) -> void:
	GameManager.begin_run(20 + _results.size(), 1, RunLoadout.new())
	Events.glimmer_collected.emit(glimmers)
	Events.player_died.emit(GameTypes.DeathCause.HAZARD)
	Events.revive_declined.emit()


func _on_revive_offered(height_m: int) -> void:
	_offers.append(Vector2i(FREE_OFFER, height_m))


func _on_ad_revive_offered(height_m: int) -> void:
	_offers.append(Vector2i(AD_OFFER, height_m))


func _on_player_revived() -> void:
	_revived += 1


func _on_run_ended(result: RunResult) -> void:
	_results.append(result)


func _on_earnings_doubled(extra: int) -> void:
	_doubled.append(extra)
