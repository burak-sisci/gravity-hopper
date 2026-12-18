extends GdUnitTestSuite
## AdService seri akışı (M7-05, GDD §21, ADR-126): seri ödülü (GDD örneği, hemen kayıt), günlük
## sınır, taban ödül, bozulma / bozulmama kuralları ve diriliş / ×2 reklamlarının seriye
## karışmaması.
## Ödül ve akış testleri ad_service_test.gd'de. Sahte arka uç ve geçici kayıtla çalışır.

const BASE_DAY: int = 20800
const SECONDS_PER_DAY: int = 86400
## Orta aşama turları (≈ 140): T = %5 → 7 (GDD §21 örneği).
const MID_RUN_EARNED: int = 140
const MID_REWARDS: Array[int] = [7, 14, 28, 56, 112, 112, 112, 112, 112, 112]

var _now: int = 0
var _fake: FakeAdBackend
var _started: Array[GameTypes.AdPurpose] = []
var _finished: Array[Array] = []
var _availability: Array[bool] = []
var _rewards: Array[int] = []
var _changes: Array[Vector3i] = []


func before_test() -> void:
	Progression.reset()
	GameManager.reset()
	_now = BASE_DAY * SECONDS_PER_DAY + 12 * 3600
	DailyChallenge.clock = func() -> int: return _now
	_started.clear()
	_finished.clear()
	_availability.clear()
	_rewards.clear()
	_changes.clear()
	Events.ad_started.connect(_on_ad_started)
	Events.ad_finished.connect(_on_ad_finished)
	Events.ad_availability_changed.connect(_on_availability_changed)
	Events.ad_streak_rewarded.connect(_on_streak_rewarded)
	Events.ad_streak_changed.connect(_on_streak_changed)
	for index: int in 5:
		Progression.ads.record_run(MID_RUN_EARNED, 5)
	_fake = FakeAdBackend.new()
	AdService.set_consent(GameTypes.AdConsent.NON_PERSONALIZED)


func after_test() -> void:
	Events.ad_started.disconnect(_on_ad_started)
	Events.ad_finished.disconnect(_on_ad_finished)
	Events.ad_availability_changed.disconnect(_on_availability_changed)
	Events.ad_streak_rewarded.disconnect(_on_streak_rewarded)
	Events.ad_streak_changed.disconnect(_on_streak_changed)
	AdService.use_backend(null)
	AdService.set_consent(GameTypes.AdConsent.NON_PERSONALIZED)
	Events.ad_streak_screen_closed.emit()
	AudioServer.set_bus_mute(AudioServer.get_bus_index(AudioManager.MASTER_BUS), false)
	DailyChallenge.clock = Callable()
	GameManager.reset()
	Progression.reset()


## Seri ödülü GDD örneğiyle: T = 7 → 7, 14, 28, 56, 112, 112; her ödül hemen cüzdana ve kayda
## yazılır.
func test_streak_rewards_follow_the_gdd_example_and_save_immediately() -> void:
	AdService.use_backend(_fake)
	assert_int(AdService.streak_base()).is_equal(7)
	var wallet: int = 0
	for index: int in 6:
		assert_int(AdService.streak_next_reward()).is_equal(MID_REWARDS[index])
		AdService.show_rewarded(GameTypes.AdPurpose.STREAK)
		wallet += MID_REWARDS[index]
		assert_int(Progression.glimmers).is_equal(wallet)
		# Kayıt hemen diske indi: yeniden yükleme aynı cüzdanı ve bugünkü sayacı verir.
		Progression.reload()
		assert_int(Progression.glimmers).is_equal(wallet)
		assert_int(Progression.ads.streak_ads_today()).is_equal(index + 1)
	assert_array(_rewards).is_equal([7, 14, 28, 56, 112, 112])
	# Gösterilen adım 5'te durur; durum olayı sıradaki ödülü ve kalan hakkı taşır.
	assert_int(AdService.streak_step()).is_equal(5)
	assert_int(AdService.streak_position()).is_equal(7)
	var last: Vector3i = _changes[_changes.size() - 1]
	assert_int(last.x).is_equal(5)
	assert_int(last.y).is_equal(112)
	assert_int(last.z).is_equal(4)


## Günde en çok 10 seri reklamı: 10'uncudan sonra hak biter, izleme isteği reklam göstermez;
## toplam tam 111 × T. UTC gece yarısında hak yeniden 10 olur.
func test_the_daily_limit_is_ten_and_resets_at_utc_midnight() -> void:
	AdService.use_backend(_fake)
	for index: int in 10:
		Events.ad_streak_watch_requested.emit()
	assert_int(Progression.glimmers).is_equal(111 * 7)
	assert_int(AdService.streak_ads_left()).is_equal(0)
	var shows: int = _fake.show_count
	Events.ad_streak_watch_requested.emit()
	assert_int(_fake.show_count).is_equal(shows)
	assert_int(Progression.glimmers).is_equal(111 * 7)
	# Gece yarısına bir saniye kala hak yok; gece yarısında yeniden 10.
	_now = (BASE_DAY + 1) * SECONDS_PER_DAY - 1
	assert_int(AdService.streak_ads_left()).is_equal(0)
	_now = (BASE_DAY + 1) * SECONDS_PER_DAY
	assert_int(AdService.streak_ads_left()).is_equal(10)
	Events.ad_streak_screen_closed.emit()
	Events.ad_streak_watch_requested.emit()
	assert_int(Progression.glimmers).is_equal(111 * 7 + 7)


## Taban ödül son 5 turdan hesaplanır ve kayıttan okunur; yeni tur bitince değişir.
func test_the_base_follows_the_last_five_finished_runs() -> void:
	AdService.use_backend(_fake)
	assert_int(AdService.streak_base()).is_equal(7)
	GameManager.begin_run(5, 1, RunLoadout.new())
	Events.glimmer_collected.emit(400)
	Events.player_died.emit(GameTypes.DeathCause.HAZARD)
	# Hazır reklam varken ölüm reklamlı diriliş teklif eder; Vazgeç turu bitirir.
	Events.revive_declined.emit()
	# Son 5: 140 × 4 + 400 = 960 / 5 = 192 → %5 = 9,6 → 10.
	assert_int(AdService.streak_base()).is_equal(10)


## Seri bozulma kuralları: ekran kapanınca, tur başlayınca ve uygulama gerçekten arka plana
## geçince bozulur; reklamın yol açtığı duraklama, erken kapanış, hata ve dolum yok bozmaz.
func test_the_streak_breaks_when_the_screen_closes() -> void:
	AdService.use_backend(_fake)
	_watch(3)
	assert_int(AdService.streak_position()).is_equal(4)
	Events.ad_streak_screen_closed.emit()
	assert_int(AdService.streak_position()).is_equal(1)
	assert_int(AdService.streak_next_reward()).is_equal(7)


func test_the_streak_breaks_when_a_run_starts() -> void:
	AdService.use_backend(_fake)
	_watch(2)
	GameManager.begin_run(9, 1, RunLoadout.new())
	assert_int(AdService.streak_position()).is_equal(1)


func test_the_streak_breaks_when_the_app_really_goes_to_background() -> void:
	AdService.use_backend(_fake)
	_watch(2)
	# Reklam bitişinin ardındaki kısa pay geçti (gerçek arka plan bundan sonra gelir). Testler
	# sabit kare hızıyla koştuğu için duvar saati beklenmez: pay sonu elle çekilir.
	AdService._pause_guard_until_msec = 0
	AdService.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	assert_int(AdService.streak_position()).is_equal(1)


## Tam ekran reklamın yol açtığı uygulama duraklaması arka plana geçmek değildir (reklam sürerken
## ve bitişinden hemen sonra).
func test_the_pause_caused_by_a_full_screen_ad_does_not_break_the_streak() -> void:
	_fake.manual = true
	AdService.use_backend(_fake)
	AdService.show_rewarded(GameTypes.AdPurpose.STREAK)
	AdService.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	_fake.finish()
	# Kapanış geri çağrısı duraklama bildiriminden önce gelse de seri korunur.
	AdService.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	assert_int(AdService.streak_position()).is_equal(2)
	assert_int(Progression.glimmers).is_equal(7)


func test_no_fill_early_close_and_errors_do_not_break_the_streak() -> void:
	AdService.use_backend(_fake)
	_watch(2)
	assert_int(AdService.streak_position()).is_equal(3)
	_fake.show_script = FakeAdBackend.ShowScript.CLOSE_EARLY
	Events.ad_streak_watch_requested.emit()
	_fake.show_script = FakeAdBackend.ShowScript.SHOW_ERROR
	Events.ad_streak_watch_requested.emit()
	_fake.show_script = FakeAdBackend.ShowScript.REWARD
	_fake.load_ok = false
	AdService.use_backend(null)
	AdService.use_backend(_fake)
	Events.ad_streak_watch_requested.emit()
	assert_array(_finished[_finished.size() - 1]).is_equal([GameTypes.AdPurpose.STREAK,
			GameTypes.AdOutcome.NO_FILL])
	# Seri sıralaması aynı kaldı; hak yalnızca ödüllü reklamlarda azaldı.
	assert_int(AdService.streak_position()).is_equal(3)
	assert_int(AdService.streak_ads_left()).is_equal(8)
	assert_int(Progression.glimmers).is_equal(21)


## Diriliş ve ×2 reklamları seriye karışmaz: ödül yazılmaz, adım ilerlemez.
func test_revive_and_double_ads_do_not_touch_the_streak() -> void:
	AdService.use_backend(_fake)
	AdService.show_rewarded(GameTypes.AdPurpose.REVIVE)
	AdService.show_rewarded(GameTypes.AdPurpose.DOUBLE)
	assert_int(AdService.streak_position()).is_equal(1)
	assert_int(Progression.glimmers).is_equal(0)
	assert_int(AdService.streak_ads_left()).is_equal(10)


func _watch(count: int) -> void:
	for index: int in count:
		Events.ad_streak_watch_requested.emit()


func _on_ad_started(purpose: GameTypes.AdPurpose) -> void:
	_started.append(purpose)


func _on_ad_finished(purpose: GameTypes.AdPurpose, outcome: GameTypes.AdOutcome) -> void:
	_finished.append([purpose, outcome])


func _on_availability_changed(available: bool) -> void:
	_availability.append(available)


func _on_streak_rewarded(amount: int) -> void:
	_rewards.append(amount)


func _on_streak_changed(next_step: int, next_reward: int, ads_left: int) -> void:
	_changes.append(Vector3i(next_step, next_reward, ads_left))
